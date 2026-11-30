import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/router/routes.dart';
import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:campus_assistant/shared/widgets/data_view.dart';
import 'package:campus_assistant/shared/widgets/page_body.dart';

import 'home_lessons.dart';

import 'package:campus_assistant/shared/widgets/news_tile.dart';
import 'package:campus_assistant/shared/widgets/event_card.dart';
import 'package:campus_assistant/shared/widgets/ui/ui.dart' as ui;
import 'package:campus_assistant/features/tasks/presentation/tasks_section.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = CampusTokens.of(context), l = strings(context);
    final now = ref.watch(clockProvider).asData?.value ?? DateTime.now();
    final group = ref.watch(appSettingsProvider).selectedGroup;
    final user = ref.watch(displayProfileProvider);
    final result = ref.watch(campusDataProvider), data = result.asData?.value;
    final next = data == null ? null : nextLesson(data.lessons, group, now);
    final today = data == null
        ? null
        : lessonsForDay(data.lessons, now.weekday, group);
    final remaining = today?.where(
      (lesson) =>
          lesson.id != next?.lesson.id &&
          lesson.endMinutes > now.hour * 60 + now.minute,
    );
    final news = data?.news.toList() ?? [];
    news.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    final events =
        data?.events.where((event) => !event.startAt.isBefore(now)).toList() ??
        [];
    events.sort((a, b) => a.startAt.compareTo(b.startAt));
    String starts(DateTime start) {
      if (!start.isAfter(now)) return l.currentClass;
      final gap = start.difference(now);
      if (DateUtils.isSameDay(start, now)) {
        return gap.inMinutes < 60
            ? l.startsIn('${gap.inMinutes}')
            : l.homeStartsInHours('${gap.inHours}', '${gap.inMinutes % 60}');
      }
      if (DateUtils.isSameDay(start, now.add(const Duration(days: 1)))) {
        return l.homeTomorrowAt(
          '${start.hour.toString().padLeft(2, '0')}:${start.minute.toString().padLeft(2, '0')}',
        );
      }
      return MaterialLocalizations.of(context).formatCompactDate(start);
    }

    final theme = Theme.of(context);
    final highlighted = next?.lesson;
    final event = events.firstOrNull;
    final recentNews = news.firstOrNull;

    return Scaffold(
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [t.heroStart, t.background, t.background],
            stops: const [0, .42, 1],
          ),
        ),
        child: SafeArea(
          child: PageBody(
            child: RefreshIndicator(
              onRefresh: () => ref.read(campusDataProvider.notifier).refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(t.space16),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              MaterialLocalizations.of(context)
                                  .formatFullDate(now),
                              style: theme.textTheme.bodySmall,
                            ),
                            SizedBox(height: t.space4),
                            Text(
                              l.welcome(
                                user?.displayName ?? user?.email ?? l.guest,
                              ),
                              style: theme.textTheme.titleLarge,
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: t.space8),
                      IconButton(
                        tooltip: l.notificationsTitle,
                        onPressed: () => showDialog<void>(
                          context: context,
                          builder: (c) => AlertDialog(
                            title: Text(l.notificationsTitle),
                            content: Text(l.noNotifications),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(c),
                                child: Text(tr(c, 'Понятно')),
                              ),
                            ],
                          ),
                        ),
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    ],
                  ),
                  SizedBox(height: t.space16),
                  if (data != null && data.origin.isCached)
                    SourceNotice(data: data),
                  if (highlighted != null && next != null) ...[
                    FeaturedLesson(
                      key: const ValueKey('home-featured-lesson'),
                      lesson: highlighted,
                      status: isCurrentLesson(highlighted, now)
                          ? l.currentClass
                          : l.nextClass,
                      countdown: next.start.isAfter(now)
                          ? starts(next.start)
                          : null,
                      onDetails: () => context.pushNamed(
                        Routes.lesson,
                        pathParameters: {'id': highlighted.id},
                      ),
                      onRoute: () => context.goNamed(
                        Routes.map,
                        queryParameters: {
                          'building':
                              highlighted.buildingId ??
                              data?.buildings
                                  .where((b) => b.name == highlighted.building)
                                  .firstOrNull
                                  ?.id ??
                              '',
                          'room': highlighted.room,
                        },
                      ),
                    ),
                    SizedBox(height: t.space16),
                  ],
                  if (data == null) ...[
                    if (result.hasError)
                      ui.ErrorState(
                        title: tr(context, 'Не удалось обновить данные'),
                        message: result.error.toString(),
                        onRetry: () =>
                            ref.read(campusDataProvider.notifier).refresh(),
                      )
                    else
                      const ui.CampusLoadingBar(),
                    SizedBox(height: t.space24),
                  ],
                  if (remaining != null) ...[
                    ui.SectionHeader(
                      title: l.todayClasses,
                      onAll: () => context.goNamed(Routes.schedule),
                    ),
                    SizedBox(height: t.space16),
                    if (remaining.isEmpty)
                      Text(
                        l.homeNoRemainingClasses,
                        style: theme.textTheme.bodySmall,
                      ),
                    for (final lesson in remaining)
                      Padding(
                        padding: EdgeInsets.only(bottom: t.space8),
                        child: HomeTimelineEntry(
                          lesson: lesson,
                          onTap: () => context.pushNamed(
                            Routes.lesson,
                            pathParameters: {'id': lesson.id},
                          ),
                        ),
                      ),
                    SizedBox(height: t.space8),
                  ],
                  TasksSection(
                    onViewAll: () => context.pushNamed(Routes.tasks),
                  ),
                  SizedBox(height: t.space16),
                  if (data != null) ...[
                    ui.SectionHeader(
                      title: l.homeCampusNews,
                      onAll: () => context.goNamed(
                        Routes.feed,
                        queryParameters: {if (event != null) 'tab': 'events'},
                      ),
                    ),
                    SizedBox(height: t.space8),
                    if (event != null)
                      EventCard(
                        event: event,
                        onTap: () => context.pushNamed(
                          Routes.event,
                          pathParameters: {'id': event.id},
                        ),
                      )
                    else if (recentNews != null)
                      NewsTile(
                        item: recentNews,
                        onTap: () => context.pushNamed(
                          Routes.news,
                          pathParameters: {'id': recentNews.id},
                        ),
                      )
                    else
                      Text(
                        l.noUpcomingEvents,
                        style: theme.textTheme.bodySmall,
                      ),
                    if (!data.origin.isCached) SourceNotice(data: data),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
