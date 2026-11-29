import 'dart:convert';

class UserSnapshot {
  const UserSnapshot({
    required this.group,
    required this.favorites,
    required this.updatedAt,
  });
  factory UserSnapshot.empty() => UserSnapshot(
    group: 'CS-221',
    favorites: const {},
    updatedAt: DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );
  final String group;
  final Set<String> favorites;
  final DateTime updatedAt;
  Map<String, Object> toJson() => {
    'group': group,
    'favorites': favorites.toList(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };
  factory UserSnapshot.fromJson(Map<String, Object?> json) => UserSnapshot(
    group: json['group'] as String,
    favorites: Set.unmodifiable((json['favorites'] as List).cast<String>()),
    updatedAt: DateTime.parse(json['updatedAt'] as String),
  );

  static UserSnapshot? tryDecode(Object? raw) {
    if (raw is! String || raw.isEmpty) return null;
    try {
      return UserSnapshot.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }
}

abstract interface class UserSyncRepository {
  Future<UserSnapshot?> read(String uid);
  Future<UserSnapshot> saveIfNewer(String uid, UserSnapshot snapshot);
}
