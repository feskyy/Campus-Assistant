import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_repository.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/di/preferences_provider.dart';
import 'package:campus_assistant/core/di/storage_providers.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/features/feed/presentation/feed_screen.dart';
import 'package:campus_assistant/features/home/presentation/home_screen.dart';
import 'package:campus_assistant/features/map/presentation/map_screen.dart';
import 'package:campus_assistant/features/profile/presentation/profile_screen.dart';
import 'package:campus_assistant/features/schedule/presentation/schedule_screen.dart';
import 'package:campus_assistant/l10n/app_localizations_en.dart';
import 'package:campus_assistant/main.dart';
import 'package:campus_assistant/shared/widgets/lesson_card.dart';
import 'package:campus_assistant/shared/widgets/ui/photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _l = AppLocalizationsEn();

Future<void> _launchDemo(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'locale_code': 'en'});
  final prefs = await SharedPreferences.getInstance();
  final store = MemoryLocalStore();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      localStoreProvider.overrideWithValue(store),
      firebaseReadyProvider.overrideWithValue(false),
      campusRepositoryProvider.overrideWithValue(
        CampusRepository(prefs: prefs, store: store, baseUrl: ''),
      ),
      clockProvider.overrideWith(
        (ref) => Stream.value(DateTime(2026, 10, 12, 10)),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const CampusAssistantApp(),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(LoginScreen), findsOneWidget);

  // The release login screen has no guest button. Use the test-only session.
  container.read(authControllerProvider.notifier).enterDemo();
  await tester.pumpAndSettle();
  expect(find.byType(HomeScreen), findsOneWidget);
  expect(find.byType(LoginScreen), findsNothing);
}

Future<void> _navigate(WidgetTester tester, String label) async {
  final nav = find.byWidgetPredicate(
    (widget) => widget is NavigationBar || widget is NavigationRail,
  );
  await tester.tap(
    find.descendant(of: nav, matching: find.text(label)).hitTestable(),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('demo startup, primary navigation and group timetable', (
    tester,
  ) async {
    await _launchDemo(tester);
    await _navigate(tester, _l.schedule);
    expect(find.text(_l.groupLabel('CS-221')), findsOneWidget);
    final lessons = find.byType(LessonCard);
    expect(
      tester.widgetList<LessonCard>(lessons).map((card) => card.lesson.group),
      everyElement('CS-221'),
    );
    await _tapVisible(tester, find.text(_l.groupLabel('CS-221')));
    await _tapVisible(tester, find.widgetWithText(ListTile, 'SE-231'));
    expect(find.text(_l.groupLabel('SE-231')), findsOneWidget);
    final selected = tester
        .widgetList<LessonCard>(lessons)
        .map((card) => card.lesson)
        .toList();
    expect(selected, isNotEmpty);
    expect(selected.map((lesson) => lesson.group), everyElement('SE-231'));
    expect(
      selected.map((lesson) => lesson.weekday),
      everyElement(DateTime.monday),
    );

    await _navigate(tester, _l.feed);
    expect(find.byType(FeedScreen), findsOneWidget);
    await _navigate(tester, _l.navMap);
    expect(find.byType(MapScreen), findsOneWidget);
    await _navigate(tester, _l.navProfile);
    expect(find.byType(ProfileScreen), findsOneWidget);
    await _navigate(tester, _l.home);
    expect(find.byType(HomeScreen), findsOneWidget);
    await _navigate(tester, _l.schedule);
    expect(find.text(_l.groupLabel('SE-231')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('create, edit and delete a task then add and remove a favorite', (
    tester,
  ) async {
    await _launchDemo(tester);
    await _navigate(tester, _l.schedule);
    await _tapVisible(tester, find.byTooltip(_l.tasksNew));

    final title = find.byKey(const ValueKey('task-title-input'));
    final save = find.byKey(const ValueKey('task-save-button'));
    await tester.enterText(title, 'Integration task');
    await _tapVisible(tester, save);
    final created = find.text('Integration task');
    await tester.scrollUntilVisible(
      created,
      280,
      scrollable: find
          .descendant(
            of: find.byType(ScheduleScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await _tapVisible(tester, created);
    await tester.enterText(title, 'Updated integration task');
    await _tapVisible(tester, save);
    expect(created, findsNothing);
    expect(find.text('Updated integration task'), findsOneWidget);
    await _tapVisible(
      tester,
      find.byTooltip('${_l.tasksActions}: Updated integration task'),
    );
    await _tapVisible(tester, find.text(_l.tasksDelete));
    expect(find.text(_l.tasksDeleteConfirm), findsOneWidget);
    await _tapVisible(
      tester,
      find.widgetWithText(FilledButton, _l.tasksDelete),
    );
    expect(find.text('Updated integration task'), findsNothing);

    await _navigate(tester, _l.feed);
    final card = find.byType(ListingCard).first;
    final favorite = find.descendant(
      of: card,
      matching: find.byTooltip(_l.uiFavorites4),
    );
    expect(tester.widget<ListingCard>(card).favorite, isFalse);
    await _tapVisible(tester, favorite);
    expect(tester.widget<ListingCard>(card).favorite, isTrue);

    final filter = find.widgetWithText(FilterChip, _l.uiFavorites4);
    await tester.drag(find.byType(ListView).first, const Offset(0, 600));
    await tester.pumpAndSettle();
    await _tapVisible(tester, filter);
    expect(find.byType(ListingCard), findsOneWidget);
    await _tapVisible(tester, favorite);
    expect(find.byType(ListingCard), findsNothing);
    expect(find.text(_l.uiNoResults5), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
