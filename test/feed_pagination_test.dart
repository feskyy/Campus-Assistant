import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/di/preferences_provider.dart';
import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/features/feed/domain/entities/campus_event.dart';
import 'package:campus_assistant/features/feed/domain/entities/news_item.dart';
import 'package:campus_assistant/features/feed/presentation/feed_screen.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:campus_assistant/l10n/app_localizations_en.dart';
import 'package:campus_assistant/shared/widgets/ui/photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FeedFixture implements CampusDataSource {
  bool refreshed = false;

  CampusData snapshot() => CampusData(
    lessons: [],
    news: [
      for (var i = 1; i <= 12; i++)
        NewsItem(
          id: 'news-$i',
          title: i == 1 && refreshed ? 'Updated article' : 'Article $i',
          summary: '',
          category: i == 1 ? 'Research' : 'Campus',
          publishedAt: DateTime(2026, 10, i),
        ),
    ],
    events: [
      for (var i = 1; i <= 12; i++)
        CampusEvent(
          id: 'event-$i',
          title: 'Event $i',
          description: '',
          location: 'Campus',
          startAt: DateTime(2026, 10, i),
          tags: i == 12 ? ['Workshop'] : const [],
        ),
    ],
    origin: CampusDataOrigin.cachedDemoApi,
    cachedAt: DateTime(2026, 10, 12),
  );

  @override
  CampusData? cached() => null;

  @override
  Future<CampusData> load() async => snapshot();
}

Future<ProviderContainer> openFeed(
  WidgetTester tester,
  FeedFixture repository, {
  bool events = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      campusRepositoryProvider.overrideWithValue(repository),
    ],
  );
  addTearDown(container.dispose);
  container.read(authControllerProvider.notifier).enterDemo();
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: FeedScreen(initialEvents: events),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

ScrollController feedScroll(WidgetTester tester) =>
    tester.widget<ListView>(find.byType(ListView)).controller!;

void main() {
  final l = AppLocalizationsEn();
  for (final events in [false, true]) {
    testWidgets(
      '${events ? 'events' : 'news'} append on scroll without duplicates',
      (tester) async {
        await openFeed(tester, FeedFixture(), events: events);
        final first = events ? 'Event 1' : 'Article 12';
        final fifth = events ? 'Event 5' : 'Article 8';
        final last = events ? 'Event 12' : 'Article 1';
        expect(find.text(first), findsOneWidget);
        expect(find.text(fifth), findsNothing);
        final controller = feedScroll(tester);
        final firstExtent = controller.position.maxScrollExtent;

        await tester.scrollUntilVisible(
          find.text(fifth),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(controller.position.maxScrollExtent, greaterThan(firstExtent));
        expect(find.text(fifth), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text(last),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(last), findsOneWidget);
        expect(find.text(l.feedLoadMore), findsNothing);

        controller.jumpTo(0);
        await tester.pumpAndSettle();
        expect(find.text(first), findsOneWidget);
      },
    );
  }

  testWidgets(
    'search, category, favorites and refresh use the cached full feed',
    (tester) async {
      final repository = FeedFixture();
      final container = await openFeed(tester, repository);
      expect(find.text(l.sourceCachedDemoLabel), findsOneWidget);
      final search = find.byType(TextField);
      await tester.enterText(search, 'Article 1');
      await tester.pump(const Duration(milliseconds: 310));
      await tester.pumpAndSettle();
      expect(find.text('Article 11'), findsOneWidget);
      expect(find.text('Article 9'), findsNothing);
      await tester.tap(find.text('Research'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListingCard, 'Article 1'), findsOneWidget);
      expect(find.text('Article 11'), findsNothing);

      await container.read(favoritesProvider.notifier).toggle('news', 'news-1');
      await tester.pumpAndSettle();
      expect(
        tester.widget<ListingCard>(find.byType(ListingCard)).favorite,
        isTrue,
      );
      await tester.tap(find.widgetWithText(FilterChip, l.uiFavorites4));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListingCard, 'Article 1'), findsOneWidget);
      await tester.enterText(search, '');
      await tester.pump(const Duration(milliseconds: 310));
      repository.refreshed = true;
      await tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator))
          .onRefresh();
      await tester.pumpAndSettle();
      expect(find.text('Updated article'), findsOneWidget);
      expect(
        tester.widget<ListingCard>(find.byType(ListingCard)).favorite,
        isTrue,
      );
    },
  );

  testWidgets('event tags match events beyond the first page', (tester) async {
    await openFeed(tester, FeedFixture(), events: true);
    expect(find.text('Event 12'), findsNothing);
    await tester.tap(find.widgetWithText(FilterChip, 'Workshop'));
    await tester.pumpAndSettle();
    expect(find.text('Event 12'), findsOneWidget);
    expect(find.text('Event 1'), findsNothing);
  });
}
