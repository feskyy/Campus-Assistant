import 'package:campus_assistant/core/theme/app_theme.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';
import 'package:campus_assistant/features/home/presentation/home_lessons.dart';
import 'package:campus_assistant/features/feed/presentation/detail_screen.dart';

import 'image_test_support.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/main.dart';
import 'package:campus_assistant/shared/widgets/ui/ui.dart';
import 'package:campus_assistant/features/map/presentation/map_screen.dart';

void main() {
  for (final width in [390.0, 1280.0]) {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      testWidgets('featured lesson fits $width in ${theme.brightness}', (
        tester,
      ) async {
        tester.view.physicalSize = Size(width, 850);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var opened = false, routed = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: FeaturedLesson(
                lesson: const Lesson(
                  id: 'long',
                  subject: 'A long software architecture and distributed application development course',
                  teacher: 'A. Teacher',
                  building: 'Main',
                  room: '214',
                  weekday: 1,
                  startMinutes: 540,
                  endMinutes: 630,
                ),
                status: 'Next class',
                countdown: '25 min',
                onDetails: () => opened = true,
                onRoute: () => routed = true,
              ),
            ),
          ),
        );
        final art = find.byKey(const ValueKey('home-featured-art'));
        expect(tester.getSize(art).width, width == 390 ? 118 : 160);
        expect(find.text('09:00\u201310:30'), findsOneWidget);
        expect(find.textContaining('Main \u00B7'), findsOneWidget);
        await tester.tap(find.byType(PillButton));
        expect(routed, isTrue);
        expect(opened, isFalse);
        await tester.tap(find.textContaining('A long software architecture'));
        expect(opened, isTrue);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'next lesson route targets room; category filters photo listings',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clockProvider.overrideWith(
              (ref) => Stream.value(DateTime(2026, 10, 12, 8, 35)),
            ),
          ],
          child: const CampusAssistantApp(),
        ),
      );
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).first))
          .read(authControllerProvider.notifier)
          .enterDemo();
      await settleCampus(tester);
      expect(find.textContaining('через 25 мин'), findsOneWidget);
      final featured = tester.widget<FeaturedLesson>(
        find.byKey(const ValueKey('home-featured-lesson')),
      );
      expect(
        tester
            .widgetList<HomeTimelineEntry>(find.byType(HomeTimelineEntry))
            .every((card) => card.lesson.id != featured.lesson.id),
        isTrue,
      );
      expect(
        find.text(
          '${featured.lesson.startTime}\u2013${featured.lesson.endTime}',
        ),
        findsOneWidget,
      );
      final title = find.text(featured.lesson.subject);
      await tester.ensureVisible(title);
      await tester.tap(title);
      await settleCampus(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold).first),
      );
      final detail = tester.widget<DetailScreen>(find.byType(DetailScreen));
      expect(detail.kind, 'lesson');
      expect(detail.id, 'l1');
      container.read(routerProvider).pop();
      await settleCampus(tester);
      await tester.ensureVisible(find.text('Маршрут'));
      await settleCampus(tester);
      await tester.tap(find.text('Маршрут'));
      await settleCampus(tester);
      expect(tester.widget<MapScreen>(find.byType(MapScreen)).room, '214');
      expect(tester.widget<MapScreen>(find.byType(MapScreen)).building, 'main');
      await tester.scrollUntilVisible(
        find.text('Этаж 2 · Аудитория 214'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await settleCampus(tester);
      expect(find.text('Этаж 2 · Аудитория 214'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Главная'),
        ),
      );
      await settleCampus(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Лента'),
        ),
      );
      await settleCampus(tester);
      await tester.tap(find.text('События'));
      await settleCampus(tester);
      final sportCategory = find.widgetWithText(FilterChip, 'Спорт');
      await tester.scrollUntilVisible(
        sportCategory,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(sportCategory);
      await settleCampus(tester);
      await tester.tap(find.text('Спорт'));
      await settleCampus(tester);
      await tester.scrollUntilVisible(
        find.text('Студенческий турнир по волейболу'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await settleCampus(tester);
      expect(find.text('Студенческий турнир по волейболу'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ListingCard),
          matching: find.text('Хакатон Mobile Dev Weekend'),
        ),
        findsNothing,
      );
      expect(find.byType(CampusImage), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
