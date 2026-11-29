import 'dart:convert';
import 'dart:io';

import 'package:campus_assistant/core/data/demo_content.dart';
import 'package:campus_assistant/features/schedule/domain/entities/study_group.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const groupJson = <String, Object?>{
    'id': 'cs-221',
    'code': 'CS-221',
    'programCode': 'CS',
    'year': 2,
  };

  test('StudyGroup round-trips JSON and reads the explicit year', () {
    final group = StudyGroup.fromJson(groupJson);
    expect(group.toJson(), groupJson);
    expect(StudyGroup.fromJson({...groupJson, 'year': 3}).year, 3);
  });

  test('StudyGroup rejects missing, blank or incorrectly typed fields', () {
    for (final key in groupJson.keys) {
      final missing = {...groupJson}..remove(key);
      expect(() => StudyGroup.fromJson(missing), throwsFormatException);
      for (final value in key == 'year' ? [0, 5, '2', 2.0] : ['', ' ', 1]) {
        expect(
          () => StudyGroup.fromJson({...groupJson, key: value}),
          throwsFormatException,
          reason: '$key: $value',
        );
      }
    }
  });

  test('embedded demo fixture matches the canonical JSON', () {
    final canonical = jsonDecode(
      File('backend/campus_demo.json').readAsStringSync(),
    );
    expect(demoContent, canonical);
    final groups = (demoContent['groups'] as List<Object?>)
        .cast<Map<String, Object?>>()
        .map(StudyGroup.fromJson);
    expect(groups.length, 16);
  });
}
