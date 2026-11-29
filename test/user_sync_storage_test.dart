import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/data/user_sync_engine.dart';
import 'package:campus_assistant/core/di/sync_providers.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/domain/user_sync_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'auth_fake_test.dart' show FakeAuthRepository;
import 'user_data_isolation_test.dart' show alice, DelayedRemote, open, sample;
import 'user_sync_test.dart' show FakeSyncRepository;

class FailingSnapshotStore extends MemoryLocalStore {
  String? failKey;
  Object? failValue;
  Future<void> Function(String, Object)? beforeWrite;
  @override
  Future<void> write(String key, Object value) async {
    await beforeWrite?.call(key, value);
    if (key == failKey && (failValue == null || failValue == value)) {
      failKey = null;
      throw StateError('Injected storage failure');
    }
    await super.write(key, value);
  }
}

class RecordingRemote extends FakeSyncRepository {
  var saveCalls = 0;

  @override
  Future<UserSnapshot> saveIfNewer(String uid, UserSnapshot snapshot) {
    saveCalls++;
    return super.saveIfNewer(uid, snapshot);
  }
}

void main() {
  test('failed pending write can be retried without losing the edit', () async {
    final store = FailingSnapshotStore()..failKey = 'sync_pending:alice';
    final remote = FakeSyncRepository();
    final engine = UserSyncEngine(
      uid: 'alice',
      repository: remote,
      store: store,
      apply: (_) async {},
    );
    final edit = UserSnapshot(
      group: 'ALICE',
      favorites: {'news:a'},
      updatedAt: DateTime.utc(2026),
    );
    await expectLater(engine.enqueue(edit), throwsStateError);
    expect(store.read('sync_pending:alice'), isNull);
    expect(remote.remote, isNull);
    expect(engine.readLocal().favorites, {'news:a'});
    expect(await engine.flush(), isTrue);
    expect(remote.remote?.favorites, {'news:a'});
  });
  test('a durable pending record survives local cache failure', () async {
    final store = FailingSnapshotStore()..failKey = 'sync_local:alice';
    final remote = FakeSyncRepository();
    final engine = UserSyncEngine(
      uid: 'alice',
      repository: remote,
      store: store,
      apply: (_) async {},
    );
    await expectLater(engine.enqueue(sample('first')), throwsStateError);
    expect(store.read('sync_local:alice'), isNull);
    expect(engine.readLocal().favorites, sample('first').favorites);
    expect(await engine.flush(), isTrue);
    expect(remote.remote?.favorites, sample('first').favorites);
    expect(store.read('sync_pending:alice'), '');
  });

  test(
    'newer queued edit survives older failure and queues stay separate',
    () async {
      final store = FailingSnapshotStore()..failKey = 'sync_pending:alice';
      final remoteA = FakeSyncRepository(), remoteB = FakeSyncRepository();
      final a = UserSyncEngine(
        uid: 'alice',
        repository: remoteA,
        store: store,
        apply: (_) async {},
      );
      final b = UserSyncEngine(
        uid: 'bob',
        repository: remoteB,
        store: store,
        apply: (_) async {},
      );
      final older = expectLater(a.enqueue(sample('old')), throwsStateError);
      final newer = a.enqueue(sample('new'));
      await Future.wait([older, newer, b.enqueue(sample('bob'))]);
      expect(a.readLocal().favorites, sample('new').favorites);
      expect(b.readLocal().favorites, sample('bob').favorites);
      expect(await a.flush(), isTrue);
      expect(await b.flush(), isTrue);
      expect(remoteA.remote?.favorites, sample('new').favorites);
      expect(remoteB.remote?.favorites, sample('bob').favorites);
    },
  );

  test(
    'failed rollback stays hidden and is repaired by a new session',
    () async {
      final store = FailingSnapshotStore();
      final initial = jsonEncode(sample('original').toJson());
      await store.write('sync_local:alice', initial);
      final remote = FakeSyncRepository()..remote = sample('stale');
      final started = Completer<void>(), release = Completer<void>();
      store.beforeWrite = (key, value) async {
        if (key == 'sync_local:alice' && value != initial) {
          started.complete();
          await release.future;
        }
      };
      var active = true;
      final old = UserSyncEngine(
        uid: 'alice',
        repository: remote,
        store: store,
        isCurrent: () => active,
        apply: (_) async => fail('expired callback'),
      );
      final inFlight = old.flush();
      await started.future;
      active = false;
      store.beforeWrite = null;
      store.failValue = initial;
      store.failKey = 'sync_local:alice';
      release.complete();
      expect(await inFlight, isFalse);
      expect(store.read('sync_local:alice'), isNot(initial));

      final current = UserSyncEngine(
        uid: 'alice',
        repository: FakeSyncRepository(),
        store: store,
        apply: (_) async {},
      );
      expect(current.readLocal().favorites, sample('original').favorites);
      expect(await current.flush(), isTrue);
      expect(store.read('sync_local:alice'), initial);
    },
  );

  for (final (name, corrupt) in <(String, Object)>[
    ('invalid JSON', '{'),
    ('wrong value type', 17),
    ('missing fields', '{"group":"ALICE"}'),
    (
      'invalid date',
      '{"group":"ALICE","favorites":["news:a"],"updatedAt":"invalid"}',
    ),
  ]) {
    test('corrupt snapshots are recoverable: $name', () async {
      final store = FailingSnapshotStore();
      final remote = RecordingRemote();
      final engine = UserSyncEngine(
        uid: 'alice',
        repository: remote,
        store: store,
        apply: (_) async {},
      );
      const localKey = 'sync_local:alice', pendingKey = 'sync_pending:alice';
      final valid = jsonEncode(sample('alice').toJson());

      await store.write(localKey, valid);
      await store.write(pendingKey, corrupt);
      expect(engine.readLocal().favorites, sample('alice').favorites);
      expect(await engine.flush(), isTrue);
      expect(remote.remote, isNull);
      expect(store.read(pendingKey), corrupt);

      await store.write(localKey, corrupt);
      expect(engine.readLocal().favorites, isEmpty);
      expect(await engine.flush(), isTrue);
      expect(remote.remote, isNull);
      expect(store.read(localKey), corrupt);
      expect(store.read(pendingKey), corrupt);
      expect(remote.saveCalls, 0);

      await store.write(pendingKey, valid);
      expect(engine.readLocal().favorites, sample('alice').favorites);
      expect(await engine.flush(), isTrue);
      expect(remote.remote?.favorites, sample('alice').favorites);
      expect(store.read(localKey), corrupt);
      expect(store.read(pendingKey), valid);

      final newer = UserSnapshot(
        group: 'NEW',
        favorites: {'news:server'},
        updatedAt: DateTime.utc(2027),
      );
      remote.remote = newer;
      expect(await engine.flush(), isTrue);
      expect(store.read(pendingKey), valid);
      expect(remote.saveCalls, 1);
    });

    test('corrupt demo snapshot remains untouched: $name', () async {
      final store = FailingSnapshotStore();
      final auth = FakeAuthRepository();
      final remote = DelayedRemote();
      await store.write('user_demo_snapshot', corrupt);
      final (container, _) = await open(store, remote, auth);
      container.read(authControllerProvider.notifier).enterDemo();
      expect(container.read(favoritesProvider), isEmpty);
      expect(container.read(userDataProvider).group, 'CS-221');
      expect(store.read('user_demo_snapshot'), corrupt);
      expect(remote.saves, isEmpty);
    });
  }

  test(
    'successful edit survives a recreated container and store wrapper',
    () async {
      final store = FailingSnapshotStore();
      final (first, _) = await open(
        store,
        DelayedRemote(),
        FakeAuthRepository(currentUser: alice),
      );
      await first.read(favoritesProvider.notifier).toggle('event', 'saved');
      final reopened = MemoryLocalStore()..values.addAll(store.values);
      final remote = DelayedRemote();
      final (second, _) = await open(
        reopened,
        remote,
        FakeAuthRepository(currentUser: alice),
      );
      expect(second.read(favoritesProvider), {'event:saved'});
      expect(remote.saves.every((call) => call.$1 == alice.uid), isTrue);
    },
  );
}
