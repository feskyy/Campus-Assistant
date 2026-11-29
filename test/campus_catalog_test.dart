import 'dart:convert';
import 'dart:typed_data';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_repository.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/data/static_data.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/domain/network_exception.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const base = 'https://campus.example.test';
const cacheKey = 'campus_cache_v1:$base';
const catalogOnly = {
  'id': 'catalog-only',
  'code': 'CATALOG-ONLY',
  'programCode': 'CS',
  'year': 4,
};

class CatalogAdapter implements HttpClientAdapter {
  String groupsBody = jsonEncode([catalogOnly]);
  String? marker = 'demo';
  int groupsStatus = 200;
  DioExceptionType? failure;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final path = options.uri.path;
    paths.add(path);
    final groups = path == '/groups';
    if (groups && failure != null) {
      throw DioException(type: failure!, requestOptions: options);
    }
    return ResponseBody.fromString(
      switch (path) {
        '/groups' => groupsBody,
        '/schedule' => jsonEncode(
          StaticData.lessons.map((e) => e.toJson()).toList(),
        ),
        _ => '[]',
      },
      groups ? groupsStatus : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (!groups || marker != null)
          'x-campus-data-source': [if (groups) marker! else 'demo'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryLocalStore store;
  late SharedPreferences prefs;
  late CatalogAdapter adapter;
  late Dio dio;
  late CampusRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = MemoryLocalStore();
    adapter = CatalogAdapter();
    dio = Dio()..httpClientAdapter = adapter;
    repository = CampusRepository(
      prefs: prefs,
      store: store,
      baseUrl: base,
      dio: dio,
    );
    addTearDown(dio.close);
  });

  test(
    'catalog-only and timetable codes survive offline and provider refresh',
    () async {
      final online = await repository.load();
      expect(online.origin, CampusDataOrigin.demoApi);
      expect(online.groups!.single.toJson(), catalogOnly);
      expect(online.lessons, hasLength(161));
      expect(online.knownGroupCodes, containsAll(['CATALOG-ONLY', 'CS-221']));
      expect(
        online.lessons.any((lesson) => lesson.group == 'CATALOG-ONLY'),
        isFalse,
      );
      expect(
        adapter.paths,
        unorderedEquals([
          '/schedule',
          '/news',
          '/events',
          '/subjects',
          '/teachers',
          '/buildings',
          '/groups',
        ]),
      );
      final date = repository.cached()!.cachedAt;
      expect(date, isNotNull);
      adapter.failure = DioExceptionType.connectionError;
      final offline = await repository.load();
      expect(offline.groups!.single.toJson(), catalogOnly);
      expect(offline.origin, CampusDataOrigin.cachedDemoApi);
      expect(offline.cachedAt, date);
      expect(offline.refreshFailed, isTrue);

      adapter.failure = null;
      final container = ProviderContainer(
        overrides: [
          campusRepositoryProvider.overrideWithValue(repository),
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      container.read(authControllerProvider.notifier).enterDemo();
      await container
          .read(appSettingsProvider.notifier)
          .setSelectedGroup('SAVED-CODE');
      await container.read(campusDataProvider.future);
      await container.read(campusDataProvider.notifier).refresh();
      final refreshed = container.read(campusDataProvider).requireValue;
      expect(refreshed.groups!.single.toJson(), catalogOnly);
      expect(refreshed.refreshFailed, isFalse);
      expect(container.read(appSettingsProvider).selectedGroup, 'SAVED-CODE');
    },
  );

  test('old server 404 loads data and caches only observed codes', () async {
    adapter.groupsStatus = 404;
    adapter.groupsBody = '{';
    final online = await repository.load();
    expect(online.origin, CampusDataOrigin.demoApi);
    expect(online.groups, isNull);
    expect(online.refreshFailed, isFalse);
    expect(online.lessons, hasLength(161));
    expect(
      online.knownGroupCodes,
      online.lessons.map((lesson) => lesson.group).toSet(),
    );
    expect(online.toJson(), isNot(contains('groups')));
    final offline = repository.cached()!;
    expect(offline.groups, isNull);
    expect(offline.knownGroupCodes, online.knownGroupCodes);
  });

  test('empty successful catalog is preserved and only supplied codes have metadata', () async {
    adapter.groupsBody = '[]';
    final online = await repository.load();
    expect(online.groups, isEmpty);
    expect(online.knownGroupCodes, contains('CS-221'));
    expect(repository.cached()!.groups, isEmpty);
  });

  test('old cache uses its own lessons, date and legacy origin', () async {
    final lesson = {
      ...StaticData.lessons.first.toJson(),
      'group': 'LEGACY-ONLY',
    };
    final legacy = jsonEncode({
      'lessons': [lesson, lesson],
      'news': [],
      'events': [],
      '_source': 'Демонстрационные данные REST API — не данные университета',
      '_cachedAt': '2026-10-14T10:30:00Z',
    });
    await store.write(cacheKey, legacy);
    final cached = repository.cached()!;
    expect(cached.groups, isNull);
    expect(cached.knownGroupCodes, {'LEGACY-ONLY'});
    expect(cached.cachedAt, DateTime.utc(2026, 10, 14, 10, 30));
    expect(cached.origin, CampusDataOrigin.cachedDemoApi);
    expect(store.read(cacheKey), legacy);

    final other = CampusRepository(
      prefs: prefs,
      store: store,
      baseUrl: 'https://other-campus.example.test',
      dio: dio,
    );
    expect(other.cached(), isNull);
    await other.load();
    expect(other.cached()!.groups!.single.toJson(), catalogOnly);
    expect(repository.cached()!.knownGroupCodes, {'LEGACY-ONLY'});
  });

  final corruptCatalogs = <String, Object?>{
    'null field': null,
    'non-array': {},
    'non-object item': [1],
    'invalid record': [
      {...catalogOnly, 'year': 0},
    ],
    'duplicate ID': [
      catalogOnly,
      {...catalogOnly, 'code': 'SECOND'},
    ],
    'duplicate code': [
      catalogOnly,
      {...catalogOnly, 'id': 'second'},
    ],
  };

  for (final entry in corruptCatalogs.entries) {
    test(
      'invalid catalog rejected on HTTP and in cache: ${entry.key}',
      () async {
        adapter.groupsBody = jsonEncode(entry.value);
        await expectLater(repository.load(), throwsA(isA<ParsingException>()));
        expect(store.read(cacheKey), isNull);
        final raw = jsonEncode({
          'lessons': [],
          'news': [],
          'events': [],
          'groups': entry.value,
        });
        await store.write(cacheKey, raw);
        expect(repository.cached(), isNull);
        expect(store.read(cacheKey), raw);
      },
    );
  }

  for (final (name, status, body, failure, expected) in [
    (
      'HTTP 500',
      500,
      '{',
      null,
      isA<ServerException>().having((e) => e.statusCode, 'status', 500),
    ),
    (
      'timeout',
      200,
      '[]',
      DioExceptionType.receiveTimeout,
      isA<TimeoutException>(),
    ),
    (
      'connection failure',
      200,
      '[]',
      DioExceptionType.connectionError,
      isA<NetworkException>(),
    ),
    ('malformed JSON', 200, '{', null, isA<ParsingException>()),
  ]) {
    test('$name uses normal failure policy with and without cache', () async {
      adapter.groupsStatus = status;
      adapter.groupsBody = body;
      adapter.failure = failure;
      await expectLater(repository.load(), throwsA(expected));

      adapter.groupsStatus = 200;
      adapter.groupsBody = jsonEncode([catalogOnly]);
      adapter.failure = null;
      await repository.load();
      final raw = store.read(cacheKey);
      adapter.groupsStatus = status;
      adapter.groupsBody = body;
      adapter.failure = failure;
      final cached = await repository.load();
      expect(cached.groups!.single.toJson(), catalogOnly);
      expect(cached.origin, CampusDataOrigin.cachedDemoApi);
      expect(cached.refreshFailed, isTrue);
      expect(store.read(cacheKey), raw);
    });
  }

  for (final marker in ['api', null]) {
    test('groups marker $marker cannot label the snapshot demo', () async {
      adapter.marker = marker;
      expect((await repository.load()).origin, CampusDataOrigin.api);
      expect(repository.cached()!.origin, CampusDataOrigin.cachedApi);
    });
  }
}
