import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:campus_assistant/core/domain/auth_repository.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class PushGateway {
  Future<void> requestPermission();
  Future<String?> token();
  Future<void> revokeToken();
  Future<void> write(String uid, String bindingId, String token);
  Future<void> remove(String uid, String bindingId);
  Stream<String> get tokens;
  Stream<PushEvent> get foreground;
  Stream<PushEvent> get opened;
  Future<PushEvent?> initial();
}

class _FirebasePushGateway implements PushGateway {
  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  @override
  Future<void> requestPermission() async {
    final permission = await _messaging.requestPermission();
    if (permission.authorizationStatus != AuthorizationStatus.authorized) {
      throw StateError('Notification permission denied');
    }
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Future<void> revokeToken() async {
    try {
      await _messaging.setAutoInitEnabled(false);
    } finally {
      await _messaging.deleteToken();
    }
  }

  DocumentReference<Map<String, dynamic>> _device(String uid, String id) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(id);

  @override
  Future<void> write(String uid, String bindingId, String token) =>
      _device(uid, bindingId).set({'token': token});

  @override
  Future<void> remove(String uid, String bindingId) =>
      _device(uid, bindingId).delete();

  @override
  Stream<String> get tokens => _messaging.onTokenRefresh;

  PushEvent _event(RemoteMessage message, {required bool opened}) => (
    data: message.data,
    text: [
      message.data['title'] ?? message.notification?.title,
      message.data['body'] ?? message.notification?.body,
    ].whereType<String>().where((text) => text.isNotEmpty).join('\n'),
    opened: opened,
  );

  @override
  Stream<PushEvent> get foreground => FirebaseMessaging.onMessage.map(
    (message) => _event(message, opened: false),
  );

  @override
  Stream<PushEvent> get opened => FirebaseMessaging.onMessageOpenedApp.map(
    (message) => _event(message, opened: true),
  );

  @override
  Future<PushEvent?> initial() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : _event(message, opened: true);
  }
}

class _Binding {
  _Binding(this.session, this.id, this.isCurrent);
  final ProfileSession session;
  final String id;
  final bool Function() isCurrent;
  Future<void> writes = Future.value();
  bool ready = false;
  String? refreshedToken;
}

class FirebaseNotificationRepository implements NotificationRepository {
  FirebaseNotificationRepository(this._prefs, {PushGateway? gateway})
    : _gateway = gateway ?? _FirebasePushGateway();

  static const _storageKey = 'fcm_device_binding';
  final SharedPreferences _prefs;
  final PushGateway _gateway;
  _Binding? _active;
  Future<void> _deviceWork = Future.value();
  Future<void> _preferencesWork = Future.value();
  final _cleanup = Expando<Future<void>>();
  bool _allowRestore = true;

  bool _current(_Binding binding) =>
      identical(_active, binding) && binding.isCurrent();

  // The device-wide token and local record are each changed in order.
  Future<T> _onDevice<T>(Future<T> Function() work) {
    final operation = _deviceWork.then((_) => work());
    _deviceWork = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return operation;
  }

  Future<void> _store(_Binding? binding) {
    final operation = _preferencesWork.then((_) async {
      if (binding != null && !_current(binding)) return;
      final saved = binding == null
          ? await _prefs.remove(_storageKey)
          : await _prefs.setString(
              _storageKey,
              jsonEncode({'uid': binding.session.uid, 'id': binding.id}),
            );
      if (!saved) throw StateError('Could not store notification registration');
    });
    _preferencesWork = operation.catchError((Object _) {});
    return operation;
  }

  ({String uid, String id})? _stored() {
    final raw = _prefs.get(_storageKey);
    if (raw is! String) return null;
    try {
      final value = jsonDecode(raw);
      if (value case {'uid': final String uid, 'id': final String id}) {
        if (uid.isNotEmpty && RegExp(r'^[a-f0-9]{32}$').hasMatch(id)) {
          return (uid: uid, id: id);
        }
      }
    } on FormatException {
      // Invalid local data cannot authorize a message.
    }
    return null;
  }

  String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  Future<void> _write(_Binding binding, String token) {
    final operation = binding.writes.then((_) async {
      if (!_current(binding)) return;
      await _gateway.write(binding.session.uid, binding.id, token);
      if (!_current(binding)) {
        // A write already accepted by Firestore may finish after logout.
        // Its unique ID prevents this cleanup from touching a fresh session.
        await _gateway.remove(binding.session.uid, binding.id);
      }
    });
    binding.writes = operation.catchError((Object _) {});
    return operation;
  }

  Future<void> _start(
    ProfileSession session,
    bool Function() isCurrent, {
    required bool prompt,
  }) async {
    if (!isCurrent()) return;
    if (prompt) await _gateway.requestPermission();
    if (!isCurrent()) return;
    final old = _active;
    if (old != null && identical(old.session, session)) return;
    if (old != null) unawaited(disable(old.session).catchError((Object _) {}));

    final stored = _allowRestore ? _stored() : null;
    _allowRestore = false;
    final restored = stored?.uid == session.uid;
    final binding = _Binding(
      session,
      restored ? stored!.id : _newId(),
      isCurrent,
    );
    _active = binding;
    try {
      final token = await _onDevice(() async {
        if (!_current(binding)) return null;
        if (!restored) {
          // Migrate the previous token-as-document-ID layout when its owner
          // is still signed in. Rotating also invalidates any orphaned token.
          if (stored == null &&
              _prefs.get('notifications_owner') == session.uid) {
            final legacyToken = await _gateway.token();
            if (!_current(binding)) return null;
            if (legacyToken != null) {
              unawaited(
                _gateway
                    .remove(session.uid, legacyToken)
                    .catchError((Object _) {}),
              );
            }
          }
          await _gateway.revokeToken();
        }
        return _current(binding) ? _gateway.token() : null;
      });
      if (!_current(binding)) return;
      if (token == null || token.isEmpty) {
        throw StateError('No notification token');
      }
      await _store(binding);
      if (!_current(binding)) return;
      await _write(binding, token);
      if (_current(binding)) {
        binding.ready = true;
        final refreshed = binding.refreshedToken;
        if (refreshed != null && refreshed != token) {
          await _write(binding, refreshed);
        }
      }
    } catch (_) {
      if (_current(binding)) {
        unawaited(disable(session).catchError((Object _) {}));
      }
      throw StateError('Could not register this device for notifications');
    }
  }

  @override
  Future<void> enable(ProfileSession session, bool Function() isCurrent) =>
      _start(session, isCurrent, prompt: true);

  @override
  Future<void> disable(ProfileSession session) {
    final binding = _active;
    final ongoing = _cleanup[session];
    if (binding == null && ongoing != null) return ongoing;
    // Stale disposal must not revoke the next session's device token.
    if (binding != null && !identical(binding.session, session)) {
      return Future.value();
    }
    final stored = _stored();
    final legacy =
        binding == null &&
        stored == null &&
        _allowRestore &&
        _prefs.get('notifications_owner') == session.uid;
    if (binding == null && stored?.uid != session.uid && !legacy) {
      return Future.value();
    }
    _active = null;
    _allowRestore = false;
    final id = binding?.id ?? stored?.id;
    final operation = Future.wait<void>([
      _store(null),
      if (id != null) Future.sync(() => _gateway.remove(session.uid, id)),
      _onDevice(() async {
        if (legacy) {
          try {
            final token = await _gateway.token();
            if (token != null) {
              unawaited(
                _gateway.remove(session.uid, token).catchError((Object _) {}),
              );
            }
          } finally {
            await _gateway.revokeToken();
          }
        } else {
          await _gateway.revokeToken();
        }
      }),
    ], eagerError: true).then<void>((_) {});
    _cleanup[session] = operation;
    // Same sign-in can enable again after disabling.
    unawaited(
      operation.then<void>(
        (_) {
          if (identical(_cleanup[session], operation)) _cleanup[session] = null;
        },
        onError: (Object _, StackTrace _) {
          if (identical(_cleanup[session], operation)) _cleanup[session] = null;
        },
      ),
    );
    return operation;
  }

  @override
  Stream<PushEvent> events(ProfileSession session, bool Function() isCurrent) {
    late final StreamController<PushEvent> output;
    final subscriptions = <StreamSubscription<Object?>>[];
    var listening = true;

    void forward(PushEvent event, {bool initial = false}) {
      final binding = _active;
      if (!listening ||
          binding == null ||
          !_current(binding) ||
          !identical(binding.session, session) ||
          (!binding.ready && !initial) ||
          event.data['recipientUid'] != session.uid ||
          event.data['bindingId'] != binding.id) {
        return;
      }
      output.add(event);
    }

    output = StreamController<PushEvent>(
      onListen: () {
        final startup = _start(session, isCurrent, prompt: false);
        subscriptions.addAll([
          _gateway.foreground.listen(forward, onError: (Object _) {}),
          _gateway.opened.listen(forward, onError: (Object _) {}),
          _gateway.tokens.listen((token) {
            final binding = _active;
            if (listening &&
                binding != null &&
                identical(binding.session, session) &&
                _current(binding) &&
                token.isNotEmpty) {
              if (!binding.ready) {
                binding.refreshedToken = token;
              } else {
                unawaited(_write(binding, token).catchError((Object _) {}));
              }
            }
          }, onError: (Object _) {}),
        ]);
        unawaited(startup.catchError((Object _) {}));
        // Read the cold-start payload before a potentially offline Firestore write.
        unawaited(
          _gateway
              .initial()
              .then((event) {
                if (event != null) forward(event, initial: true);
              })
              .catchError((Object _) {}),
        );
      },
      onCancel: () async {
        listening = false;
        await Future.wait(
          subscriptions.map((subscription) => subscription.cancel()),
        );
      },
    );
    return output.stream;
  }
}
