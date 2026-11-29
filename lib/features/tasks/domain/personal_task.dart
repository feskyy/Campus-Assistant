import 'dart:convert';

const maxTaskPhotoBytes = 1024 * 1024;

bool isValidTaskPhoto(String value) {
  if (value.isEmpty || value.length > ((maxTaskPhotoBytes + 2) ~/ 3) * 4) {
    return false;
  }
  try {
    return base64Decode(value).length <= maxTaskPhotoBytes;
  } on FormatException {
    return false;
  }
}

class PersonalTask {
  const PersonalTask({
    required this.id,
    required this.title,
    this.notes = '',
    this.dueDate,
    this.completed = false,
    this.photoBase64,
  });
  final String id, title, notes;
  final DateTime? dueDate;
  final bool completed;
  final String? photoBase64;
  PersonalTask copyWith({
    String? title,
    String? notes,
    DateTime? dueDate,
    bool clearDueDate = false,
    bool? completed,
    String? photoBase64,
    bool clearPhoto = false,
  }) => PersonalTask(
    id: id,
    title: title ?? this.title,
    notes: notes ?? this.notes,
    dueDate: clearDueDate ? null : dueDate ?? this.dueDate,
    completed: completed ?? this.completed,
    photoBase64: clearPhoto ? null : photoBase64 ?? this.photoBase64,
  );
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'notes': notes,
    'dueDate': dueDate?.toIso8601String(),
    'completed': completed,
    if (photoBase64 != null) 'photoBase64': photoBase64,
  };
  factory PersonalTask.fromJson(Map<String, Object?> value) {
    final id = value['id'],
        title = value['title'],
        notes = value['notes'],
        completed = value['completed'],
        rawDate = value['dueDate'];
    if (id is! String ||
        id.isEmpty ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > 120 ||
        notes is! String ||
        notes.length > 1000 ||
        completed is! bool) {
      throw const FormatException('Invalid personal task');
    }
    final photo = value['photoBase64'];
    if (photo != null && (photo is! String || !isValidTaskPhoto(photo))) {
      throw const FormatException('Invalid task photo');
    }
    final date = rawDate is String ? DateTime.tryParse(rawDate) : null;
    if (rawDate != null &&
        (date == null || date.year < 1900 || date.year > 2200)) {
      throw const FormatException('Invalid task date');
    }
    return PersonalTask(
      id: id,
      title: title,
      notes: notes,
      dueDate: date,
      completed: completed,
      photoBase64: photo as String?,
    );
  }
}

abstract interface class PersonalTaskRepository {
  List<PersonalTask> read();
  Future<void> save(List<PersonalTask> tasks);
}
