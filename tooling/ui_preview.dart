import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/core/theme/app_theme.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:campus_assistant/learning/design/design_showcase_screen.dart';
// Isolated visual-review entry point. Production authentication is unchanged.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_assistant/main.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/router/routes.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/features/tasks/data/local_task_repository.dart';
import 'package:campus_assistant/features/tasks/domain/personal_task.dart';
import 'package:campus_assistant/core/di/storage_providers.dart';

class PreviewSession extends AuthController {
  @override
  SessionMode build() => Uri.base.queryParameters['screen'] == Routes.login
      ? SessionMode.signedOut
      : SessionMode.demo;
}

class _LongLessonPreview extends CampusController {
  @override
  Future<CampusData> build() async {
    final original = await super.build();
    final json = original.toJson();
    final lessons = json['lessons'] as List<Map<String, Object?>>;
    json['lessons'] = [
      for (final lesson in lessons)
        if (lesson['id'] == 'l1')
          {
            ...lesson,
            'subject': Uri.base.queryParameters['locale'] == 'en'
                ? 'Software architecture and distributed application development'
                : 'Архитектура программного обеспечения и разработка распределённых приложений',
          }
        else
          lesson,
    ];
    return CampusData.fromJson(json, original.origin);
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const design = 'design';
  final screen = Uri.base.queryParameters['screen'] ?? design;
  if (screen == design) {
    runApp(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: Uri.base.queryParameters['theme'] == 'dark'
            ? ThemeMode.dark
            : ThemeMode.light,
        locale: Locale(
          Uri.base.queryParameters['locale'] == 'en' ? 'en' : 'ru',
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const DesignShowcaseScreen(),
      ),
    );
    return;
  }
  final prefs = await SharedPreferences.getInstance();
  final store = MemoryLocalStore();
  final scenario = Uri.base.queryParameters['scenario'];
  final homePreview = screen == Routes.home || screen == Routes.tasks;
  final previewTime =
      DateTime.tryParse(Uri.base.queryParameters['at'] ?? '') ??
      (homePreview
          ? DateTime(2026, 10, scenario == 'free' ? 11 : 12, 8, 35)
          : null);
  if (homePreview && Uri.base.queryParameters['tasks'] != 'empty') {
    await LocalTaskRepository(store: store, owner: 'demo').save([
      PersonalTask(
        id: 'preview-seminar',
        title: Uri.base.queryParameters['locale'] == 'en'
            ? 'Prepare for the seminar'
            : 'Подготовиться к семинару',
        dueDate: previewTime,
      ),
    ]);
  }
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      appSettingsProvider.overrideWithBuild(
        (_, notifier) => notifier.build().copyWith(
          localeCode: Uri.base.queryParameters['locale'] == 'en' ? 'en' : 'ru',
          themeMode: Uri.base.queryParameters['theme'] == 'dark'
              ? ThemeMode.dark
              : ThemeMode.light,
        ),
      ),
      localStoreProvider.overrideWithValue(store),
      if (homePreview && scenario == 'long')
        campusDataProvider.overrideWith(_LongLessonPreview.new),
      firebaseReadyProvider.overrideWithValue(true),
      authControllerProvider.overrideWith(PreviewSession.new),
      authProfileStateProvider.overrideWithBuild(
        (_, _) => (user: null, session: null),
      ),
      if (previewTime != null)
        clockProvider.overrideWith((ref) => Stream.value(previewTime)),
    ],
  );
  if (Uri.base.queryParameters['screen'] != Routes.login) {
    container.read(authControllerProvider.notifier).enterDemo();
  }
  final width = switch (Uri.base.queryParameters['width']) {
    '390' => 390.0,
    '1280' => 1280.0,
    _ => null,
  };
  const app = CampusAssistantApp();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: width == null
          ? app
          : Center(
              child: SizedBox(
                width: width,
                height: double.infinity,
                child: app,
              ),
            ),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    container
        .read(routerProvider)
        .goNamed(
          screen,
          pathParameters:
              screen == Routes.lesson ||
                  screen == Routes.subject ||
                  screen == Routes.teacher ||
                  screen == Routes.news ||
                  screen == Routes.event
              ? {'id': Uri.base.queryParameters['id'] ?? 'l1'}
              : {},
          queryParameters: screen == Routes.map
              ? {
                  if (Uri.base.queryParameters['building'] != null)
                    'building': Uri.base.queryParameters['building']!,
                  if (Uri.base.queryParameters['room'] != null)
                    'room': Uri.base.queryParameters['room']!,
                }
              : {},
        );
  });
}
