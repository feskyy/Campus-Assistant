import 'package:campus_assistant/core/data/auth_state.dart';

import 'dart:async';

import 'package:campus_assistant/core/data/user_repository.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_fake_test.dart' show FakeAuthRepository;

class _App extends Fake implements FirebaseApp {
  @override
  FirebaseOptions get options => const FirebaseOptions(
    apiKey: 'test-key',
    appId: 'test-app',
    messagingSenderId: 'test',
    projectId: 'test',
  );
}

class _Auth extends Fake implements FirebaseAuth {
  @override
  User? currentUser;
  @override
  final FirebaseApp app = _App();
}

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  Completer<IdTokenResult>? tokenRead;
  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async {
    final read = tokenRead;
    return read == null ? _Token(uid) : await read.future;
  }
}

class _Token extends Fake implements IdTokenResult {
  _Token(this.uid);
  final String uid;
  @override
  String get token => 'test-token-for-$uid';
  @override
  Map<String, dynamic> get claims => {'sub': uid};
}

class _Firestore extends Fake implements FirebaseFirestore {
  final writes = <({String uid, String name, Completer<void> completion})>[];
  @override
  CollectionReference<Map<String, dynamic>> collection(String path) {
    expect(path, 'users');
    return _Users(this);
  }
}

// Test double for a controlled write, matching the approach of fake_cloud_firestore.
// ignore: subtype_of_sealed_class
class _Users extends Fake implements CollectionReference<Map<String, dynamic>> {
  _Users(this.store);
  final _Firestore store;
  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) =>
      _Document(store, path!);
}

// ignore: subtype_of_sealed_class
class _Document extends Fake
    implements DocumentReference<Map<String, dynamic>> {
  _Document(this.store, this.uid);
  final _Firestore store;
  final String uid;
  @override
  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) {
    expect(options?.merge, isTrue);
    expect(data['updatedAt'], isA<FieldValue>());
    final completion = Completer<void>();
    store.writes.add((
      uid: uid,
      name: data['name'] as String,
      completion: completion,
    ));
    return completion.future;
  }
}

class _Fixture {
  _Fixture() {
    auth.currentUser = alice;
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          final body = request.data as Map<String, dynamic>;
          expect(request.uri.host, 'identitytoolkit.googleapis.com');
          expect(request.uri.path, '/v1/accounts:update');
          expect(body['idToken'], 'test-token-for-alice');
          final completion = Completer<int>();
          requests.add((
            name: body['displayName'] as String,
            completion: completion,
          ));
          _requestSignals.remove(requests.length)?.complete();
          final code = await completion.future;
          if (code == 200) {
            handler.resolve(
              Response<Object?>(requestOptions: request, statusCode: code),
            );
          } else {
            handler.reject(DioException(requestOptions: request));
          }
        },
      ),
    );
    repository = FirebaseUserRepository(
      authOverride: auth,
      firestoreOverride: firestore,
      authHttp: dio,
    );
  }

  final alice = _User('alice');
  final auth = _Auth();
  final firestore = _Firestore();
  final requests = <({String name, Completer<int> completion})>[];
  late final FirebaseUserRepository repository;
  final _requestSignals = <int, Completer<void>>{};
  Future<void> waitForRequest(int count) async {
    if (requests.length >= count) return;
    await (_requestSignals[count] ??= Completer<void>()).future;
  }

  bool sessionCurrent = true;

  Future<void> save(String name) => repository.updateName(
    'alice',
    name,
    isSessionCurrent: () => sessionCurrent,
  );
}

Future<void> drain() => Future<void>.delayed(Duration.zero);

void main() {
  for (final next in ['bob', null]) {
    test(
      'a delayed Firestore save stops when active UID becomes $next',
      () async {
        final f = _Fixture();
        final save = expectLater(
          f.save('Alice New'),
          throwsA(ProfileNameFailure.sessionEnded),
        );
        expect(f.firestore.writes.single.uid, 'alice');
        f.auth.currentUser = next == null ? null : _User(next);
        f.firestore.writes.single.completion.complete();
        await save;
        expect(f.requests, isEmpty);
      },
    );
  }

  test(
    'old session stops even when the same UID has signed in again',
    () async {
      final f = _Fixture();
      final authSource = FakeAuthRepository(
        currentUser: const UserProfile(uid: 'alice'),
      );
      final container = ProviderContainer(
        overrides: [
          firebaseReadyProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(authSource),
        ],
      );
      addTearDown(authSource.changes.close);
      addTearDown(container.dispose);
      final subscription = container.listen(profileSessionProvider, (_, _) {});
      addTearDown(subscription.close);
      final session = subscription.read()!;
      final sessions = container.read(authProfileStateProvider.notifier);
      await drain();
      final save = expectLater(
        f.repository.updateName(
          'alice',
          'Old session',
          isSessionCurrent: () => sessions.isCurrent(session),
        ),
        throwsA(ProfileNameFailure.sessionEnded),
      );
      await container.read(authControllerProvider.notifier).signOut();
      await container.pump();
      expect(subscription.read(), isNull);
      final restored = Completer<void>();
      final reentry = container.listen(profileSessionProvider, (_, next) {
        if (next?.uid == 'alice' && !restored.isCompleted) restored.complete();
      });
      addTearDown(reentry.close);
      authSource.emitUser(const UserProfile(uid: 'alice'));
      await restored.future.timeout(const Duration(seconds: 2));
      f.firestore.writes.single.completion.complete();
      await save;
      expect(container.read(profileSessionProvider)?.uid, 'alice');
      expect(container.read(profileSessionProvider), isNot(same(session)));
      expect(f.requests, isEmpty);
    },
  );

  test('a mismatched token never submits the second write', () async {
    final f = _Fixture();
    f.alice.tokenRead = Completer<IdTokenResult>()..complete(_Token('bob'));
    final save = expectLater(f.save('Name'), throwsA(ProfileNameFailure.auth));
    f.firestore.writes.single.completion.complete();
    await save;
    expect(f.requests, isEmpty);
  });

  test('partial Auth failure permits a successful repeat', () async {
    final f = _Fixture();
    final first = expectLater(f.save('Name'), throwsA(ProfileNameFailure.auth));
    f.firestore.writes.single.completion.complete();
    await f.waitForRequest(1);
    f.requests.single.completion.complete(500);
    await first;

    final repeat = f.save('Name');
    f.firestore.writes.last.completion.complete();
    await f.waitForRequest(2);
    f.requests.last.completion.complete(200);
    await repeat;
    expect(f.firestore.writes.map((write) => write.name), ['Name', 'Name']);
    expect(f.requests.map((request) => request.name), ['Name', 'Name']);
  });

  test(
    'timeout keeps the old write serialized until its late completion',
    () async {
      final f = _Fixture();
      final first = f.save('Old');
      f.firestore.writes.single.completion.complete();
      await f.waitForRequest(1);
      final request = f.requests.single;
      await expectLater(
        first.timeout(Duration.zero),
        throwsA(isA<TimeoutException>()),
      );
      await expectLater(f.save('New'), throwsA(ProfileNameFailure.pending));
      expect(f.firestore.writes, hasLength(1));

      request.completion.complete(200);
      await first;
      final second = f.save('New');
      f.firestore.writes.last.completion.complete();
      await f.waitForRequest(2);
      f.requests.last.completion.complete(200);
      await second;
      expect(f.requests.map((request) => request.name), ['Old', 'New']);
    },
  );

  test('a late Auth response is scoped to A after switching to B', () async {
    final f = _Fixture();
    final save = expectLater(
      f.save('Old'),
      throwsA(ProfileNameFailure.sessionEnded),
    );
    f.firestore.writes.single.completion.complete();
    await f.waitForRequest(1);
    final request = f.requests.single;
    f.sessionCurrent = false;
    f.auth.currentUser = _User('bob');
    request.completion.complete(200);
    await save;
    expect(f.requests, hasLength(1));
    expect(f.auth.currentUser?.uid, 'bob');
  });

  test('Firestore failure does not submit the Auth update', () async {
    final f = _Fixture();
    final first = expectLater(
      f.save('Name'),
      throwsA(ProfileNameFailure.firestore),
    );
    f.firestore.writes.single.completion.completeError(
      Exception('test failure'),
    );
    await first;
    expect(f.requests, isEmpty);
  });
}
