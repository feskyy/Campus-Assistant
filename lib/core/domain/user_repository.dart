class UserProfile {
  const UserProfile({required this.uid, this.displayName, this.email});
  final String uid;
  final String? displayName, email;
}

enum ProfileNameFailure implements Exception {
  sessionEnded,
  pending,
  firestore,
  auth,
}

abstract interface class UserRepository {
  Stream<String?> watchName(String uid);
  Future<void> updateName(
    String uid,
    String name, {
    required bool Function() isSessionCurrent,
  });
}
