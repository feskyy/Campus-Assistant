import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/domain/user_sync_repository.dart';

class UserSyncEngine {
  UserSyncEngine({
    required this.uid,
    required this.repository,
    required this.store,
    required this.apply,
    this.isCurrent = _alwaysCurrent,
  });

  final String uid;
  final UserSyncRepository repository;
  final LocalStore store;
  final Future<void> Function(UserSnapshot) apply;
  final bool Function() isCurrent;
  static final _writesByStore = Expando<Map<String, _UserWrites>>();
  bool _busy = false;
  bool _flushAgain = false;

  static bool _alwaysCurrent() => true;

  String get _key => 'sync_pending:$uid';
  String get _localKey => 'sync_local:$uid';
  late final _writes = (_writesByStore[store] ??= {}).putIfAbsent(
    uid,
    _UserWrites.new,
  );

  UserSnapshot readLocal() {
    final pending = UserSnapshot.tryDecode(store.read(_key));
    final saved = UserSnapshot.tryDecode(
      _writes.previousRemoteValue ?? store.read(_localKey),
    );
    // Older versions wrote the local snapshot before the queue.
    final durable =
        pending != null &&
            (saved == null || !saved.updatedAt.isAfter(pending.updatedAt))
        ? pending
        : saved;
    return _writes.accepted ?? durable ?? UserSnapshot.empty();
  }

  Future<void> enqueue(UserSnapshot snapshot) {
    if (!isCurrent()) return Future.value();
    _writes.revision++;
    _writes.accepted = snapshot;
    // Once accepted, these writes may finish only under this owner's keys.
    return _writes.run(() => _persistEdit(snapshot));
  }

  Future<void> _persistEdit(UserSnapshot snapshot) async {
    final raw = jsonEncode(snapshot.toJson());
    await store.write(_key, raw);
    _writes.acknowledgedPending = null;
    // Until pending succeeds, keep the edit in memory for an explicit retry.
    if (identical(_writes.accepted, snapshot)) _writes.accepted = null;
    await store.write(_localKey, raw);
    _writes.previousRemoteValue = null;
  }

  Future<void> _restorePreviousValue() async {
    final previous = _writes.previousRemoteValue;
    if (previous == null) return;
    await store.write(_localKey, previous);
    _writes.previousRemoteValue = null;
  }

  Future<void> restore() async {
    if (isCurrent()) await apply(readLocal());
  }

  Future<bool> flush() async {
    if (!isCurrent()) return false;
    if (_busy) {
      _flushAgain = true;
      return false;
    }
    _busy = true;
    try {
      await _writes.tail;
      if (!isCurrent()) return false;
      if (_writes.accepted != null || _writes.previousRemoteValue != null) {
        await _writes.run(() async {
          if (!isCurrent()) return;
          final edit = _writes.accepted;
          if (edit != null) {
            await _persistEdit(edit);
          } else {
            await _restorePreviousValue();
          }
        });
        if (!isCurrent() || _writes.accepted != null) return false;
      }
      final revision = _writes.revision;
      final raw = store.read(_key);
      final pending =
          UserSnapshot.tryDecode(raw) == null ||
              raw == _writes.acknowledgedPending
          ? null
          : readLocal();
      final snapshot = pending == null
          ? await repository.read(uid)
          : await repository.saveIfNewer(uid, pending);

      bool current() =>
          isCurrent() &&
          _writes.revision == revision &&
          store.read(_key) == raw;

      if (!current()) return false;
      var applied = false;
      await _writes.run(() async {
        if (!current()) return;
        final previous = store.read(_localKey) ?? '';
        final corruptLocal =
            previous != '' && UserSnapshot.tryDecode(previous) == null;
        if (snapshot != null) {
          if (!corruptLocal) {
            _writes.previousRemoteValue = previous;
            await store.write(_localKey, jsonEncode(snapshot.toJson()));
            if (!current()) {
              await _restorePreviousValue();
              return;
            }
            _writes.previousRemoteValue = null;
          }
          await apply(snapshot);
        }
        if (!current()) return;
        if (pending != null) {
          if (corruptLocal) {
            // Keep both records: neither the corrupt bytes nor the only
            // durable valid copy should be discarded by a background refresh.
            _writes.acknowledgedPending = raw;
          } else {
            await store.write(_key, '');
          }
        }
        applied = isCurrent() && _writes.revision == revision;
      });
      return applied;
    } catch (_) {
      // The durable pending snapshot is retained for the next attempt.
      return false;
    } finally {
      _busy = false;
      if (_flushAgain && isCurrent()) {
        _flushAgain = false;
        unawaited(flush());
      }
    }
  }
}

class _UserWrites {
  Future<void> tail = Future.value();
  int revision = 0;
  UserSnapshot? accepted;
  Object? previousRemoteValue;
  Object? acknowledgedPending;

  Future<void> run(Future<void> Function() write) {
    final operation = tail.then((_) => write());
    tail = operation.catchError((Object _) {});
    return operation;
  }
}
