import 'package:campus_assistant/core/di/storage_providers.dart';

import 'dart:async';

import 'package:campus_assistant/core/di/preferences_provider.dart';
import 'package:campus_assistant/core/di/sync_providers.dart';
import 'package:campus_assistant/core/data/campus_repository.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final campusRepositoryProvider = Provider<CampusDataSource>(
  (ref) => CampusRepository(
    prefs: ref.watch(sharedPreferencesProvider),
    store: ref.watch(localStoreProvider),
  ),
);
final campusDataProvider = AsyncNotifierProvider<CampusController, CampusData>(
  CampusController.new,
);

class CampusController extends AsyncNotifier<CampusData> {
  @override
  Future<CampusData> build() async {
    final repository = ref.watch(campusRepositoryProvider);
    final cache = repository.cached();
    if (cache != null) {
      unawaited(
        Future<void>(() async {
          final next = await AsyncValue.guard(repository.load);
          if (ref.mounted) {
            state = next;
          }
        }),
      );
      return cache;
    }
    return repository.load();
  }

  Future<void> refresh() async {
    final previous = state.asData?.value;
    if (previous == null) {
      state = const AsyncLoading();
    } else if (previous.refreshFailed) {
      state = AsyncData(previous.withRefreshFailed(false));
    }
    final result = await AsyncValue.guard(
      ref.read(campusRepositoryProvider).load,
    );
    if (ref.mounted) state = result;
  }
}

final clockProvider = StreamProvider<DateTime>((ref) async* {
  yield DateTime.now();
  // Check the wall clock each second, but only rebuild when the minute changes.
  yield* Stream.periodic(
    const Duration(seconds: 1),
    (_) => DateTime.now(),
  ).distinct(
    (previous, next) =>
        previous.millisecondsSinceEpoch ~/ 60000 ==
        next.millisecondsSinceEpoch ~/ 60000,
  );
});
List<Lesson> lessonsForDay(List<Lesson> lessons, int weekday, String group) =>
    lessons.where((e) => e.weekday == weekday && e.group == group).toList()
      ..sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
bool isCurrentLesson(Lesson lesson, DateTime now) {
  final minutes = now.hour * 60 + now.minute;
  return lesson.weekday == now.weekday &&
      minutes >= lesson.startMinutes &&
      minutes < lesson.endMinutes;
}

({Lesson lesson, DateTime start})? nextLesson(
  List<Lesson> lessons,
  String group,
  DateTime now,
) {
  for (var offset = 0; offset <= 7; offset++) {
    final date = DateTime(now.year, now.month, now.day + offset);
    for (final lesson in lessonsForDay(lessons, date.weekday, group)) {
      final start = date.add(Duration(minutes: lesson.startMinutes));
      if (start.isAfter(now) || isCurrentLesson(lesson, now) && offset == 0) {
        return (lesson: lesson, start: start);
      }
    }
  }
  return null;
}

final favoritesProvider = NotifierProvider<FavoritesController, Set<String>>(
  FavoritesController.new,
);

class FavoritesController extends Notifier<Set<String>> {
  @override
  Set<String> build() =>
      ref.watch(userDataProvider.select((snapshot) => snapshot.favorites));

  Future<void> toggle(String kind, String id) =>
      ref.read(userDataProvider.notifier).toggleFavorite(kind, id);
}
