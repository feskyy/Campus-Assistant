import 'package:campus_assistant/core/utils/json_validation.dart';

class StudyGroup {
  const StudyGroup({
    required this.id,
    required this.code,
    required this.programCode,
    required this.year,
  });

  final String id;
  final String code;
  final String programCode;
  final int year;

  factory StudyGroup.fromJson(Map<String, Object?> json) => StudyGroup(
    id: jsonString(json, 'id'),
    code: jsonString(json, 'code'),
    programCode: jsonString(json, 'programCode'),
    year: jsonInt(json, 'year', 1, 4),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'code': code,
    'programCode': programCode,
    'year': year,
  };
}
