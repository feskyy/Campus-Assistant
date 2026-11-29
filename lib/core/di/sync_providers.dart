import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/user_sync_engine.dart';
import 'package:campus_assistant/core/data/user_sync_repository.dart';
import 'package:campus_assistant/core/domain/user_sync_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';
import 'storage_providers.dart';

final userSyncRepositoryProvider = Provider<UserSyncRepository>(
  (ref) => FirestoreUserSyncRepository(),
);

final userDataProvider = NotifierProvider<UserDataController, UserSnapshot>(
  UserDataController.new,
);

class UserDataController extends Notifier<UserSnapshot> {
  Future<void> Function(UserSnapshot)? _persist;
  Future<void> _demoWrites = Future.value();
  UserSnapshot? _demoSnapshot;

  @override
  UserSnapshot build() {
    final mode = ref.watch(authControllerProvider);
    _persist = null;
    if (mode == SessionMode.signedOut) return UserSnapshot.empty();

    final store = ref.watch(localStoreProvider);
    if (mode == SessionMode.demo) {
      const key = 'user_demo_snapshot';
      _persist = (snapshot) {
        _demoSnapshot = snapshot;
        final write = _demoWrites.then(
          (_) => store.write(key, jsonEncode(snapshot.toJson())),
        );
        _demoWrites = write.catchError((Object _) {});
        return write;
      };
      return _demoSnapshot ??
          UserSnapshot.tryDecode(store.read(key)) ??
          UserSnapshot.empty();
    }

    final uid = ref.watch(authUserIdProvider);
    if (uid == null) return UserSnapshot.empty();

    // The old global keys have no recorded owner. Only UID snapshots can
    // restore an authenticated account.
    var active = true;
    final engine = UserSyncEngine(
      uid: uid,
      repository: ref.watch(userSyncRepositoryProvider),
      store: store,
      isCurrent: () => active,
      apply: (snapshot) async {
        if (active) state = snapshot;
      },
    );
    final local = engine.readLocal();
    _persist = (snapshot) async {
      if (!active) return;
      // An accepted edit stays in its owner's durable queue after sign-out.
      await engine.enqueue(snapshot);
      if (active) unawaited(engine.flush());
    };
    scheduleMicrotask(() {
      if (active) unawaited(engine.flush());
    });
    final retry = Timer.periodic(const Duration(seconds: 10), (_) {
      if (active) unawaited(engine.flush());
    });
    ref.onDispose(() {
      active = false;
      _persist = null;
      retry.cancel();
    });
    return local;
  }

  Future<void> setGroup(String group) =>
      _update(group: group, favorites: state.favorites);

  Future<void> toggleFavorite(String kind, String id) {
    final key = '$kind:$id';
    final favorites = {...state.favorites};
    if (!favorites.remove(key)) favorites.add(key);
    return _update(group: state.group, favorites: favorites);
  }

  Future<void> _update({
    required String group,
    required Set<String> favorites,
  }) {
    final persist = _persist;
    if (persist == null) {
      return Future.error(StateError('User data owner unavailable'));
    }
    final snapshot = UserSnapshot(
      group: group,
      favorites: Set.unmodifiable(favorites),
      updatedAt: DateTime.now().toUtc(),
    );
    final write = persist(snapshot);
    state = snapshot;
    return write;
  }
}
