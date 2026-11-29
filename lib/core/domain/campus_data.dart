import 'package:campus_assistant/features/schedule/domain/entities/subject.dart';
import 'package:campus_assistant/features/profile/domain/entities/teacher.dart';
import 'package:campus_assistant/features/map/domain/entities/building.dart';
import 'package:campus_assistant/features/feed/domain/entities/campus_event.dart';
import 'package:campus_assistant/features/feed/domain/entities/news_item.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';

import 'package:campus_assistant/features/schedule/domain/entities/study_group.dart';

enum CampusDataOrigin {
  bundledDemo,
  demoApi,
  api,
  cachedDemoApi,
  cachedApi;

  bool get isCached => this == cachedDemoApi || this == cachedApi;
}

class CampusData {
  const CampusData({
    required this.lessons,
    required this.news,
    required this.events,
    required this.origin,
    this.subjects = const [],
    this.teachers = const [],
    this.buildings = const [],
    this.groups,
    this.refreshFailed = false,
    this.cachedAt,
  });
  final List<Lesson> lessons;
  final List<NewsItem> news;
  final List<CampusEvent> events;
  final List<Subject> subjects;
  final List<Teacher> teachers;
  final List<Building> buildings;

  /// Null means no catalog was supplied. An empty list is a supplied catalog.
  final List<StudyGroup>? groups;

  Set<String> get knownGroupCodes => {
    for (final group in groups ?? const <StudyGroup>[]) group.code,
    for (final lesson in lessons)
      if (lesson.group.trim().isNotEmpty) lesson.group,
  };
  final CampusDataOrigin origin;
  final bool refreshFailed;
  final DateTime? cachedAt;

  CampusData withRefreshFailed(bool value) => CampusData(
    lessons: lessons,
    news: news,
    events: events,
    subjects: subjects,
    teachers: teachers,
    buildings: buildings,
    groups: groups,
    origin: origin,
    cachedAt: cachedAt,
    refreshFailed: value,
  );

  Map<String, dynamic> toJson() => {
    'lessons': lessons.map((e) => e.toJson()).toList(),
    'news': news.map((e) => e.toJson()).toList(),
    'events': events.map((e) => e.toJson()).toList(),
    'subjects': subjects.map((e) => e.toJson()).toList(),
    'teachers': teachers.map((e) => e.toJson()).toList(),
    'buildings': buildings.map((e) => e.toJson()).toList(),
    if (groups case final catalog?)
      'groups': catalog.map((group) => group.toJson()).toList(),
  };
  factory CampusData.fromJson(
    Map<String, dynamic> json,
    CampusDataOrigin origin, {
    DateTime? cachedAt,
  }) => CampusData(
    lessons: _list(json['lessons']).map(Lesson.fromJson).toList(),
    news: _list(json['news']).map(NewsItem.fromJson).toList(),
    events: _list(json['events']).map(CampusEvent.fromJson).toList(),
    subjects: json['subjects'] == null
        ? []
        : _list(json['subjects']).map(Subject.fromJson).toList(),
    teachers: json['teachers'] == null
        ? []
        : _list(json['teachers']).map(Teacher.fromJson).toList(),
    buildings: json['buildings'] == null
        ? []
        : _list(json['buildings']).map(Building.fromJson).toList(),
    groups: json.containsKey('groups') ? _groups(json['groups']) : null,
    origin: origin,
    cachedAt: cachedAt,
  );

  static List<StudyGroup> _groups(Object? value) {
    final ids = <String>{};
    final codes = <String>{};
    return List.unmodifiable(
      _list(value).map((json) {
        final group = StudyGroup.fromJson(json);
        if (!ids.add(group.id) || !codes.add(group.code)) {
          throw const FormatException('Duplicate study group ID or code');
        }
        return group;
      }),
    );
  }

  static List<Map<String, dynamic>> _list(dynamic value) {
    if (value is! List) throw const FormatException('Ожидался JSON-массив');
    return value.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}

abstract interface class CampusDataSource {
  CampusData? cached();
  Future<CampusData> load();
}
