import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/di/storage_providers.dart';
import 'package:campus_assistant/core/di/sync_providers.dart';
import 'package:campus_assistant/core/di/task_providers.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:campus_assistant/core/domain/user_sync_repository.dart';
import 'package:campus_assistant/features/tasks/data/local_task_repository.dart';
import 'package:campus_assistant/features/tasks/domain/personal_task.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_fake_test.dart' show FakeAuthRepository;

class DelayedStore extends MemoryLocalStore {
  String? blockKey;
  bool visibleBeforeCompletion = false;
  final started = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> write(String key, Object value) async {
    if (key == blockKey) {
      blockKey = null;
      if (visibleBeforeCompletion) await super.write(key, value);
      started.complete();
      await release.future;
      if (visibleBeforeCompletion) return;
    }
    await super.write(key, value);
  }
}

class DelayedRemote implements UserSyncRepository {
  final reads = <String, List<Completer<UserSnapshot?>>>{};
  final saves = <(String, UserSnapshot)>[];

  @override
  Future<UserSnapshot?> read(String uid) {
    final result = Completer<UserSnapshot?>();
    (reads[uid] ??= []).add(result);
    return result.future;
  }

  @override
  Future<UserSnapshot> saveIfNewer(String uid, UserSnapshot snapshot) async {
    saves.add((uid, snapshot));
    return snapshot;
  }
}

const alice = UserProfile(uid: 'alice');
const bob = UserProfile(uid: 'bob');

UserSnapshot sample(String id) => UserSnapshot(
  group: 'group-$id',
  favorites: {'news:$id', 'event:$id'},
  updatedAt: DateTime.utc(2026),
);

Future<void> seed(LocalStore store, String uid, UserSnapshot snapshot) =>
    store.write('sync_local:$uid', jsonEncode(snapshot.toJson()));

Future<void> settle(ProviderContainer container) async {
  for (var i = 0; i < 6; i++) {
    await Future<void>.delayed(Duration.zero);
    await container.pump();
  }
}

Future<(ProviderContainer, SharedPreferences)> open(
  LocalStore store,
  DelayedRemote remote,
  FakeAuthRepository auth, {
  Map<String, Object> preferences = const {},
}) async {
  SharedPreferences.setMockInitialValues(preferences);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      localStoreProvider.overrideWithValue(store),
      userSyncRepositoryProvider.overrideWithValue(remote),
      firebaseReadyProvider.overrideWithValue(true),
      authRepositoryProvider.overrideWithValue(auth),
    ],
  );
  addTearDown(auth.changes.close);
  addTearDown(container.dispose);
  container.listen(appSettingsProvider, (_, _) {}, fireImmediately: true);
  container.listen(favoritesProvider, (_, _) {}, fireImmediately: true);
  return (container, prefs);
}

void expectData(ProviderContainer c, String? uid, UserSnapshot snapshot) {
  expect(c.read(authUserIdProvider), uid);
  expect(c.read(appSettingsProvider).selectedGroup, snapshot.group);
  expect(c.read(favoritesProvider), snapshot.favorites);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final outcome in ['delayed', 'error', 'pending']) {
    test('FIX-07 account change with $outcome remote response', () async {
      final store = DelayedStore();
      final auth = FakeAuthRepository(currentUser: alice);
      final remote = DelayedRemote();
      await seed(store, 'alice', sample('alice'));
      for (final uid in ['alice', 'bob']) {
        await LocalTaskRepository(
          store: store,
          owner: 'user:$uid',
        ).save([PersonalTask(id: uid, title: 'Task for $uid')]);
      }
      final (c, prefs) = await open(
        store,
        remote,
        auth,
        preferences: {
          'theme_mode': 'dark',
          'locale_code': 'en',
          'selected_group': 'legacy-group',
        },
      );
      expectData(c, 'alice', sample('alice'));
      await settle(c);
      await c.read(authControllerProvider.notifier).signOut();
      await settle(c);
      expectData(c, null, UserSnapshot.empty());
      expect(c.read(taskRepositoryProvider), isNull);
      await expectLater(
        c.read(favoritesProvider.notifier).toggle('news', 'no-owner'),
        throwsStateError,
      );
      await expectLater(
        c.read(appSettingsProvider.notifier).setSelectedGroup('no-owner'),
        throwsStateError,
      );

      final firstBob = Completer<(Set<String>, String)>();
      c.listen(authUserIdProvider, (_, uid) {
        if (uid == 'bob' && !firstBob.isCompleted) {
          firstBob.complete((
            c.read(favoritesProvider),
            c.read(appSettingsProvider).selectedGroup,
          ));
        }
      });
      auth.emitUser(bob);
      await settle(c);
      final (firstFavorites, firstGroup) = await firstBob.future;
      expect(firstFavorites, isEmpty);
      expect(firstGroup, 'CS-221');
      expectData(c, 'bob', UserSnapshot.empty());
      expect(c.read(taskRepositoryProvider)!.read().single.id, 'bob');
      final tasks = await c.read(personalTasksProvider.future);
      expect(tasks.single.id, 'bob');
      final request = remote.reads['bob']!.single;
      if (outcome == 'delayed') request.complete(sample('bob'));
      if (outcome == 'error') request.completeError(StateError('offline'));
      remote.reads['alice']!.single.complete(sample('stale-alice'));
      await settle(c);
      expectData(
        c,
        'bob',
        outcome == 'delayed' ? sample('bob') : UserSnapshot.empty(),
      );
      expect(remote.saves, isEmpty);
      if (outcome != 'delayed') expect(store.read('sync_local:bob'), isNull);
      expect(store.read('sync_pending:bob'), isNull);
      expect(store.read('sync_pending:alice'), isNull);

      auth.emitUser(alice);
      await settle(c);
      expectData(c, 'alice', sample('alice'));
      expect(c.read(taskRepositoryProvider)!.read().single.id, 'alice');
      expect(c.read(appSettingsProvider).themeMode, ThemeMode.dark);
      expect(c.read(appSettingsProvider).localeCode, 'en');
      expect(prefs.getString('selected_group'), 'legacy-group');
      if (outcome == 'pending') request.complete(null);
    });
  }

  test(
    'FIX-07 cold B restore keeps UID snapshots and ignores unowned legacy data',
    () async {
      final store = DelayedStore();
      final auth = FakeAuthRepository(currentUser: bob);
      final remote = DelayedRemote();
      await seed(store, 'bob', sample('bob'));
      await store.write('favorite_news_ids', ['legacy-news']);
      await store.write('favorite_event_ids', ['legacy-event']);
      final (c, prefs) = await open(
        store,
        remote,
        auth,
        preferences: {'selected_group': 'legacy-group'},
      );
      expectData(c, 'bob', sample('bob'));
      await settle(c);
      remote.reads['bob']!.single.complete(null);
      await settle(c);
      expectData(c, 'bob', sample('bob'));
      expect(store.read('favorite_news_ids'), ['legacy-news']);
      expect(store.read('favorite_event_ids'), ['legacy-event']);
      expect(prefs.getString('selected_group'), 'legacy-group');
      expect(store.read('sync_pending:bob'), isNull);
      expect(remote.saves, isEmpty);
    },
  );

  for (final returnToAlice in [false, true]) {
    test(
      'FIX-07 late local write after switch; return to A=$returnToAlice',
      () async {
        final store = DelayedStore();
        final auth = FakeAuthRepository(currentUser: alice);
        final remote = DelayedRemote();
        await seed(store, 'alice', sample('alice'));
        await seed(store, 'bob', sample('bob'));
        final (c, _) = await open(store, remote, auth);
        await settle(c);
        store.blockKey = 'sync_local:alice';
        store.visibleBeforeCompletion = true;
        remote.reads['alice']!.single.complete(sample('late-alice'));
        await store.started.future;
        auth.emitUser(bob);
        await settle(c);
        expectData(c, 'bob', sample('bob'));

        if (returnToAlice) {
          auth.emitUser(alice);
          await settle(c);
          expectData(c, 'alice', sample('alice'));
        }
        final current = returnToAlice ? 'alice' : 'bob';
        final currentSample = sample(current);
        final edit = c
            .read(favoritesProvider.notifier)
            .toggle('news', 'new-$current');
        expect(c.read(favoritesProvider), {
          ...currentSample.favorites,
          'news:new-$current',
        });
        store.release.complete();
        await edit;
        remote.reads['bob']!.first.complete(null);
        await settle(c);
        expect(c.read(authUserIdProvider), current);
        expect(c.read(favoritesProvider), {
          ...currentSample.favorites,
          'news:new-$current',
        });
        expect(c.read(appSettingsProvider).selectedGroup, currentSample.group);
        expect(remote.saves, isNotEmpty);
        for (final (uid, snapshot) in remote.saves) {
          expect(uid, current);
          expect(snapshot.group, currentSample.group);
          expect(snapshot.favorites, {
            ...currentSample.favorites,
            'news:new-$current',
          });
        }
        final own = jsonDecode(store.read('sync_local:$current') as String);
        expect(
          own['favorites'],
          unorderedEquals([...currentSample.favorites, 'news:new-$current']),
        );
        final other = returnToAlice ? 'bob' : 'alice';
        expect(store.read('sync_pending:$other'), isNull);
        expect(
          (jsonDecode(store.read('sync_local:$other') as String)
              as Map)['favorites'],
          unorderedEquals(sample(returnToAlice ? 'bob' : 'alice').favorites),
        );
        if (returnToAlice) {
          auth.emitUser(bob);
          await settle(c);
          expectData(c, 'bob', sample('bob'));
        }
      },
    );
  }

  test(
    'FIX-07 pending offline edit stays with A across logout and resume',
    () async {
      final store = DelayedStore();
      final auth = FakeAuthRepository(currentUser: alice);
      final remote = DelayedRemote();
      await seed(store, 'alice', sample('alice'));
      await seed(store, 'bob', sample('bob'));
      final (c, _) = await open(store, remote, auth);
      await settle(c);
      store.blockKey = 'sync_pending:alice';
      final edit = c
          .read(appSettingsProvider.notifier)
          .setSelectedGroup('new-group-alice');
      await store.started.future;
      await c.read(authControllerProvider.notifier).signOut();
      auth.emitUser(bob);
      await settle(c);
      expectData(c, 'bob', sample('bob'));
      store.release.complete();
      await edit;
      await settle(c);
      final pending = jsonDecode(store.read('sync_pending:alice') as String);
      expect(pending['group'], 'new-group-alice');
      expect(pending['favorites'], unorderedEquals(sample('alice').favorites));
      expect(store.read('sync_pending:bob'), isNull);
      expect(remote.saves, isEmpty);

      auth.emitUser(alice);
      await settle(c);
      expect(c.read(appSettingsProvider).selectedGroup, 'new-group-alice');
      expect(c.read(favoritesProvider), sample('alice').favorites);
      expect(remote.saves.single.$1, 'alice');
      expect(remote.saves.single.$2.group, 'new-group-alice');
      remote.reads['alice']!.single.complete(null);
      remote.reads['bob']!.single.complete(null);
    },
  );
}
