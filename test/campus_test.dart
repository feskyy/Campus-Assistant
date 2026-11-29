import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_repository.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/data/static_data.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  test('old authentication flag never grants access', () {
    SharedPreferences.setMockInitialValues({'is_authenticated': true});
    final container = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(container.dispose);
    expect(container.read(authControllerProvider), SessionMode.signedOut);
    container.read(authControllerProvider.notifier).enterDemo();
    expect(container.read(authControllerProvider), SessionMode.demo);
  });
  test('day and group filter and chronological order', () {
    final items = [
      ...StaticData.lessons.reversed,
      const Lesson(
        id: 'other',
        subject: 'Other',
        teacher: 'T',
        building: 'B',
        room: '1',
        weekday: 1,
        startMinutes: 1,
        endMinutes: 2,
        group: 'OTHER',
      ),
    ];
    final result = lessonsForDay(items, 1, 'CS-221');
    expect(result.map((e) => e.id), ['l1', 'l2', 'l3']);
    expect(lessonsForDay(items, 7, 'CS-221'), isEmpty);
  });
  test('current lesson has exclusive end and next lesson crosses days', () {
    final first = StaticData.lessons.first;
    expect(isCurrentLesson(first, DateTime(2026, 10, 12, 9)), isTrue);
    expect(isCurrentLesson(first, DateTime(2026, 10, 12, 10, 30)), isFalse);
    final next = nextLesson(
      StaticData.lessons,
      'CS-221',
      DateTime(2026, 10, 12, 23),
    );
    expect(next!.lesson.id, 'l4');
    expect(next.start, DateTime(2026, 10, 13, 9));
    expect(
      nextLesson(StaticData.lessons, 'unknown', DateTime(2026, 10, 12)),
      isNull,
    );
  });
  test('favorites restore in a new provider container', () async {
    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    first.read(authControllerProvider.notifier).enterDemo();
    await first.read(favoritesProvider.notifier).toggle('news', 'n1');
    first.dispose();
    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    second.read(authControllerProvider.notifier).enterDemo();
    expect(second.read(favoritesProvider), {'news:n1'});
    await second.read(favoritesProvider.notifier).toggle('news', 'n1');
    expect(second.read(favoritesProvider), isEmpty);
  });
  test('theme and group restore in a new provider container', () async {
    final first = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    first.read(authControllerProvider.notifier).enterDemo();
    await first.read(appSettingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await first.read(appSettingsProvider.notifier).setSelectedGroup('OTHER');
    await Future<void>.delayed(Duration.zero);
    first.dispose();
    final second = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(second.dispose);
    second.read(authControllerProvider.notifier).enterDemo();
    expect(second.read(appSettingsProvider).themeMode, ThemeMode.dark);
    expect(second.read(appSettingsProvider).selectedGroup, 'OTHER');
  });
  test('demo source is explicit and does not need network', () async {
    final data = await CampusRepository(prefs: prefs, baseUrl: '').load();
    expect(data.origin, CampusDataOrigin.bundledDemo);
    expect(data.lessons, hasLength(161));
    expect(data.groups, hasLength(16));
  });
  test('real HTTP JSON is cached and available when server stops', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    server.listen((request) {
      final payload = switch (request.uri.path) {
        '/schedule' => StaticData.lessons.map((e) => e.toJson()).toList(),
        '/news' => StaticData.news.map((e) => e.toJson()).toList(),
        '/events' => StaticData.events.map((e) => e.toJson()).toList(),
        '/groups' => StaticData.groups.map((e) => e.toJson()).toList(),
        _ => [],
      };
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(payload));
      request.response.close();
    });
    final dio = Dio();
    dio.httpClientAdapter = IOHttpClientAdapter(
      createHttpClient: () => HttpOverrides.runWithHttpOverrides(
        () => HttpClient(),
        RealHttpOverrides(),
      ),
    );
    final repository = CampusRepository(prefs: prefs, baseUrl: base, dio: dio);
    final online = await repository.load();
    expect(online.origin, CampusDataOrigin.api);
    expect(repository.cached()!.news.length, StaticData.news.length);
    final cached = repository.cached()!;
    expect(cached.groups, hasLength(16));
    expect(cached.cachedAt, isNotNull);
    await server.close(force: true);
    final offline = await repository.load();
    expect(offline.origin, CampusDataOrigin.cachedApi);
    expect(offline.refreshFailed, isTrue);
    expect(offline.lessons.length, online.lessons.length);
    expect(
      offline.groups!.map((group) => group.toJson()),
      online.groups!.map((group) => group.toJson()),
    );
    expect(offline.cachedAt, cached.cachedAt);
  });
  test('network error without cache never silently returns demo', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    await server.close(force: true);
    expect(
      CampusRepository(prefs: prefs, baseUrl: base).load(),
      throwsFormatException,
    );
  });

  for (final (label, headers, expected) in [
    ('all demo', ['demo', 'demo', 'demo', 'demo'], CampusDataOrigin.demoApi),
    ('mixed missing', ['demo', null, 'demo', 'demo'], CampusDataOrigin.api),
    (
      'mixed group marker',
      ['demo', 'demo', 'demo', 'api'],
      CampusDataOrigin.api,
    ),
    (
      'unknown marker',
      ['demo', 'unknown', 'demo', 'demo'],
      CampusDataOrigin.api,
    ),
  ]) {
    test('HTTP source classification: $label', () async {
      const base = 'https://campus.example.test';
      final store = MemoryLocalStore();
      final dio = Dio();
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            final index = [
              '/schedule',
              '/news',
              '/events',
              '/groups',
            ].indexOf(options.uri.path);
            final marker = index < 0 ? null : headers[index];
            handler.resolve(
              Response(
                requestOptions: options,
                data: <Object?>[],
                headers: Headers.fromMap({
                  if (marker != null) 'X-Campus-Data-Source': [marker],
                }),
              ),
            );
          },
        ),
      );
      final repository = CampusRepository(
        prefs: prefs,
        baseUrl: base,
        store: store,
        dio: dio,
      );
      expect((await repository.load()).origin, expected);
      final isDemo = expected == CampusDataOrigin.demoApi;
      final raw = jsonDecode(store.read('campus_cache_v1:$base') as String);
      expect(raw['_origin'], isDemo ? 'demo_api' : 'api');
      expect(raw['_source'], isNull);
      final cache = repository.cached()!;
      expect(
        cache.origin,
        isDemo ? CampusDataOrigin.cachedDemoApi : CampusDataOrigin.cachedApi,
      );
      expect(cache.refreshFailed, isFalse);
      expect(cache.cachedAt, isNotNull);
    });
  }

  test(
    'cache origin prefers stable metadata and tolerates legacy metadata',
    () async {
      const base = 'https://campus.example.test';
      const key = 'campus_cache_v1:$base';
      const legacyDemo =
          'Демонстрационные данные REST API — не данные университета';
      final store = MemoryLocalStore();
      final repository = CampusRepository(
        prefs: prefs,
        baseUrl: base,
        store: store,
      );
      for (final (metadata, expected) in [
        ({'_origin': 'api', '_source': legacyDemo}, CampusDataOrigin.cachedApi),
        (
          {'_origin': 'demo_api', '_source': 'Данные API'},
          CampusDataOrigin.cachedDemoApi,
        ),
        ({'_source': legacyDemo}, CampusDataOrigin.cachedDemoApi),
        (
          {'_origin': 'future_type', '_source': legacyDemo},
          CampusDataOrigin.cachedDemoApi,
        ),
        (
          {'_origin': 4, '_source': false, '_cachedAt': []},
          CampusDataOrigin.cachedApi,
        ),
        (
          {'_source': 'Данные API', '_cachedAt': 'invalid'},
          CampusDataOrigin.cachedApi,
        ),
        (<String, Object?>{}, CampusDataOrigin.cachedApi),
      ]) {
        await store.write(
          key,
          jsonEncode({'lessons': [], 'news': [], 'events': [], ...metadata}),
        );
        expect(repository.cached()!.origin, expected, reason: '$metadata');
        expect(repository.cached()!.cachedAt, isNull);
      }
      for (final invalid in [7, '{', '[]', '{"lessons":{}}']) {
        await store.write(key, invalid);
        expect(repository.cached(), isNull, reason: '$invalid');
        expect(store.read(key), invalid);
      }
    },
  );

  test(
    'offline-first demo cache survives failure and clears warning on recovery',
    () async {
      const base = 'https://campus.example.test';
      final store = MemoryLocalStore();
      await store.write(
        'campus_cache_v1:$base',
        '{"lessons":[],"news":[],"events":[],"_origin":"demo_api",'
            '"_cachedAt":"2026-10-14T10:30:00Z"}',
      );
      var network = Completer<bool>();
      final dio = Dio();
      addTearDown(dio.close);
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            if (await network.future) {
              handler.resolve(
                Response(
                  requestOptions: options,
                  data: <Object?>[],
                  headers: Headers.fromMap({
                    'X-Campus-Data-Source': ['demo'],
                  }),
                ),
              );
            } else {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                ),
              );
            }
          },
        ),
      );
      final repository = CampusRepository(
        prefs: prefs,
        baseUrl: base,
        store: store,
        dio: dio,
      );
      final container = ProviderContainer(
        overrides: [campusRepositoryProvider.overrideWithValue(repository)],
      );
      addTearDown(container.dispose);
      final failed = Completer<CampusData>();
      container.listen(campusDataProvider, (_, next) {
        final data = next.asData?.value;
        if (data != null && data.refreshFailed) failed.complete(data);
      });
      final initial = await container.read(campusDataProvider.future);
      expect(initial.origin, CampusDataOrigin.cachedDemoApi);
      expect(initial.cachedAt, DateTime.utc(2026, 10, 14, 10, 30));
      expect(initial.refreshFailed, isFalse);
      network.complete(false);
      final offline = await failed.future;
      expect(offline.origin, CampusDataOrigin.cachedDemoApi);
      expect(offline.cachedAt, initial.cachedAt);

      network = Completer<bool>();
      final refresh = container.read(campusDataProvider.notifier).refresh();
      expect(
        container.read(campusDataProvider).requireValue.origin,
        CampusDataOrigin.cachedDemoApi,
      );
      expect(
        container.read(campusDataProvider).requireValue.refreshFailed,
        isFalse,
      );
      network.complete(true);
      await refresh;
      final fresh = container.read(campusDataProvider).requireValue;
      expect(fresh.origin, CampusDataOrigin.demoApi);
      expect(fresh.refreshFailed, isFalse);
    },
  );

  test('invalid JSON shape rejected', () {
    expect(
      () => CampusData.fromJson({
        'lessons': {},
        'news': [],
        'events': [],
      }, CampusDataOrigin.api),
      throwsFormatException,
    );
  });
}

class RealHttpOverrides extends HttpOverrides {}
