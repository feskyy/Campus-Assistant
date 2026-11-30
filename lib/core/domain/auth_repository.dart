import 'user_repository.dart';

abstract interface class AuthRepository {
  UserProfile? get currentUser;
  Stream<UserProfile?> watchUser();
  Future<void> signIn(String email, String password);
  Future<void> register(String name, String email, String password);
  Future<void> google();
  Future<void> resetPassword(String email);
  Future<void> signOut();
}

/// An account login instance, distinct from another login with the same UID.
class ProfileSession {
  ProfileSession(this.uid);
  final String uid;
}
