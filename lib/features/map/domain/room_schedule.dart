import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';

import 'entities/building.dart';
import 'entities/room.dart';

enum RoomAvailability { free, occupied, unknown }

/// A catalog group with no timetable rows makes a free status uncertain.
bool hasTimetableForAllGroups(CampusData data) {
  final catalog = data.groups;
  if (catalog == null) return true; // Older API responses have no catalog.
  final scheduledGroups = data.lessons.map((lesson) => lesson.group).toSet();
  return catalog.every((group) => scheduledGroups.contains(group.code));
}

/// Timetable availability only: does not infer bookings or physical occupancy.
class RoomSchedule {
  factory RoomSchedule({
    required Building building,
    required Room room,
    required List<Lesson> lessons,
    required DateTime now,
    bool hasAllGroups = true,
  }) {
    final today = <Lesson>[];
    var hasRoomTimetable = false;
    for (final lesson in lessons) {
      final matchesBuilding =
          lesson.buildingId == building.id ||
          (lesson.buildingId == null && lesson.building == building.name);
      if (!matchesBuilding || lesson.room != room.number) continue;
      hasRoomTimetable = true;
      if (lesson.weekday == now.weekday) today.add(lesson);
    }
    today.sort((a, b) => a.startMinutes.compareTo(b.startMinutes));
    return RoomSchedule._(
      today,
      now.hour * 60 + now.minute,
      hasAllGroups && hasRoomTimetable,
    );
  }

  RoomSchedule._(this.today, this.minutes, this._known);

  final List<Lesson> today;
  final int minutes;
  final bool _known;
  late final List<Lesson> current = today
      .where(
        (lesson) =>
            lesson.startMinutes <= minutes && minutes < lesson.endMinutes,
      )
      .toList();
  RoomAvailability get availability {
    if (current.isNotEmpty) return RoomAvailability.occupied;
    return _known ? RoomAvailability.free : RoomAvailability.unknown;
  }

  bool get isFree => availability == RoomAvailability.free;
  Lesson? get next =>
      today.where((lesson) => lesson.startMinutes > minutes).firstOrNull;
}
