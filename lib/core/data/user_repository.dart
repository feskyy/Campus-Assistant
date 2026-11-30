import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirebaseUserRepository implements UserRepository {
  FirebaseUserRepository({
    this.authOverride,
    this.firestoreOverride,
    Dio? authHttp,
  }) : _authHttp = authHttp ?? Dio(BaseOptions(followRedirects: false));

  final FirebaseAuth? authOverride;
  final FirebaseFirestore? firestoreOverride;
  final Dio _authHttp;
  final _pendingUsers = <String>{};

  FirebaseAuth get auth => authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get firestore =>
      firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Stream<String?> watchName(String uid) => firestore
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((snapshot) => snapshot.data()?['name'] as String?);

  @override
  Future<void> updateName(
    String uid,
    String name, {
    required bool Function() isSessionCurrent,
  }) async {
    final auth = this.auth;
    final user = auth.currentUser;
    bool sessionIsActive() =>
        isSessionCurrent() && auth.currentUser?.uid == uid;

    if (user == null || user.uid != uid || !sessionIsActive()) {
      throw ProfileNameFailure.sessionEnded;
    }
    if (!_pendingUsers.add(uid)) throw ProfileNameFailure.pending;
    try {
      try {
        await firestore.collection('users').doc(uid).set({
          'name': name,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } on Exception {
        throw ProfileNameFailure.firestore;
      }
      if (!sessionIsActive()) throw ProfileNameFailure.sessionEnded;

      try {
        final credential = await user.getIdTokenResult();
        if (!sessionIsActive()) throw ProfileNameFailure.sessionEnded;
        final token = credential.token;
        if (token == null || credential.claims?['sub'] != uid) {
          throw ProfileNameFailure.auth;
        }
        // The ID token binds the write to its owner. The platform updateProfile
        // bridge can resolve against the current user and publish a stale user.
        await _authHttp.post<Object?>(
          'https://identitytoolkit.googleapis.com/v1/accounts:update',
          queryParameters: {'key': auth.app.options.apiKey},
          data: {
            'idToken': token,
            'displayName': name,
            'returnSecureToken': false,
          },
        );
      } on ProfileNameFailure {
        rethrow;
      } on Exception {
        // Dio exceptions can contain request credentials. Expose only the stage.
        throw ProfileNameFailure.auth;
      }
      if (!sessionIsActive()) throw ProfileNameFailure.sessionEnded;
    } finally {
      // The UI timeout does not release the underlying write.
      _pendingUsers.remove(uid);
    }
  }
}
