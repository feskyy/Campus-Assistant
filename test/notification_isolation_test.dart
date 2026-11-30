import 'dart:async';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/notification_repository.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_fake_test.dart' show FakeAuthRepository;

class _Gateway implements PushGateway {
  final changes = StreamController<String>.broadcast();
  final received = StreamController<PushEvent>.broadcast();
  final taps = StreamController<PushEvent>.broadcast();
  final registrations = <(String, String), String>{};
  final writes = <(String, String, String)>[];
  final removals = <(String, String)>[];
  final writeStarted = Completer<void>();
  Completer<void>? nextWrite;
  Completer<void>? deletion;
  Completer<void>? nextRevocation;
  bool failRemoval = false;
  int permissions = 0;
  int rotations = 0;
  Future<PushEvent?> cold = Future.value();

  @override
  Future<void> requestPermission() async => permissions++;
  @override
  Future<String?> token() async => 'token-$rotations';
  @override
  Future<void> revokeToken() async {
    final gate = nextRevocation;
    nextRevocation = null;
    if (gate != null) await gate.future;
    rotations++;
  }

  @override
  Future<void> write(String uid, String bindingId, String token) async {
    writes.add((uid, bindingId, token));
    if (!writeStarted.isCompleted) writeStarted.complete();
    final gate = nextWrite;
    nextWrite = null;
    if (gate != null) await gate.future;
    registrations[(uid, bindingId)] = token;
  }

  @override
  Future<void> remove(String uid, String bindingId) async {
    removals.add((uid, bindingId));
    if (deletion case final pending?) await pending.future;
    if (failRemoval) throw StateError('simulated offline deletion');
    registrations.remove((uid, bindingId));
  }

  @override
  Stream<String> get tokens => changes.stream;
  @override
  Stream<PushEvent> get foreground => received.stream;
  @override
  Stream<PushEvent> get opened => taps.stream;
  @override
  Future<PushEvent?> initial() => cold;
}

PushEvent payload(String uid, String id, {bool opened = false}) => (
  data: {'recipientUid': uid, 'bindingId': id, 'route': 'news', 'id': 'n1'},
  text: uid,
  opened: opened,
);

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  late SharedPreferences prefs;
  late _Gateway gateway;
  late FirebaseNotificationRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    gateway = _Gateway();
    repository = FirebaseNotificationRepository(prefs, gateway: gateway);
  });

  tearDown(() async {
    await gateway.changes.close();
    await gateway.received.close();
    await gateway.taps.close();
  });

  test(
    'registers A, refreshes the same binding and releases subscriptions',
    () async {
      final a = ProfileSession('alice');
      await repository.enable(a, () => true);
      final id = gateway.writes.single.$2;
      expect(gateway.writes.single, ('alice', id, 'token-1'));
      expect(gateway.permissions, 1);
      final events = <PushEvent>[];
      final sub = repository.events(a, () => true).listen(events.add);
      addTearDown(sub.cancel);
      gateway.changes.add('rotated');
      gateway.received.add(payload('alice', id));
      gateway.received.add(payload('bob', id));
      gateway.taps.add((data: {}, text: null, opened: true));
      await flush();
      expect(gateway.registrations, {('alice', id): 'rotated'});
      expect(events.map((event) => event.text), ['alice']);
      await sub.cancel();
      expect(gateway.changes.hasListener, isFalse);
      expect(gateway.received.hasListener, isFalse);
      expect(gateway.taps.hasListener, isFalse);
    },
  );

  test(
    'late A registration cannot restore ownership after switching to B',
    () async {
      final a = ProfileSession('alice');
      final b = ProfileSession('bob');
      var current = a;
      final gate = Completer<void>();
      gateway.nextWrite = gate;
      final pending = repository.enable(a, () => identical(current, a));
      await gateway.writeStarted.future;
      final oldId = gateway.writes.single.$2;
      await repository.disable(a);
      current = b;
      await repository.enable(b, () => identical(current, b));
      final newId = gateway.writes.last.$2;
      gate.complete();
      await pending;
      expect(gateway.registrations, {('bob', newId): 'token-3'});
      expect(
        gateway.removals.where((row) => row == ('alice', oldId)),
        hasLength(2),
      );

      final events = <PushEvent>[];
      final sub = repository
          .events(b, () => identical(current, b))
          .listen(events.add);
      addTearDown(sub.cancel);
      gateway.taps.add(payload('alice', oldId, opened: true));
      gateway.received.add(payload('alice', oldId));
      gateway.taps.add(payload('bob', newId, opened: true));
      await flush();
      expect(events.map((event) => event.text), ['bob']);
      expect(events.single.opened, isTrue);
    },
  );

  test(
    'same UID gets a new binding and rejects the previous cold-start message',
    () async {
      final first = ProfileSession('alice');
      final second = ProfileSession('alice');
      await repository.enable(first, () => true);
      final oldId = gateway.writes.single.$2;
      await repository.disable(first);
      expect(prefs.getString('fcm_device_binding'), isNull);
      gateway.cold = Future.value(payload('alice', oldId, opened: true));
      final events = <PushEvent>[];
      final sub = repository.events(second, () => true).listen(events.add);
      addTearDown(sub.cancel);
      await flush();
      final newId = gateway.writes.last.$2;
      expect(newId, isNot(oldId));
      expect(events, isEmpty);
      gateway.taps.add(payload('alice', newId, opened: true));
      await flush();
      expect(events, hasLength(1));
    },
  );

  test(
    'cold start restores a binding for the same persisted account',
    () async {
      final a = ProfileSession('alice');
      await repository.enable(a, () => true);
      final id = gateway.writes.single.$2;
      gateway.cold = Future.value(payload('alice', id, opened: true));
      final restarted = FirebaseNotificationRepository(prefs, gateway: gateway);
      final events = <PushEvent>[];
      final sub = restarted
          .events(ProfileSession('alice'), () => true)
          .listen(events.add);
      addTearDown(sub.cancel);
      await flush();
      expect(gateway.rotations, 1);
      expect(gateway.writes.last.$2, id);
      expect(events.single.opened, isTrue);
    },
  );

  test(
    'disabling again invalidates an enable queued behind an old revocation',
    () async {
      final a = ProfileSession('alice');
      await repository.enable(a, () => true);
      final oldCleanup = Completer<void>();
      gateway.nextRevocation = oldCleanup;
      final firstDisable = repository.disable(a);
      final reenable = repository.enable(a, () => true);
      await flush();
      final secondDisable = repository.disable(a);
      oldCleanup.complete();
      await Future.wait([firstDisable, reenable, secondDisable]);
      expect(gateway.registrations, isEmpty);
      expect(gateway.writes, hasLength(1));
      expect(prefs.getString('fcm_device_binding'), isNull);
    },
  );

  test(
    'disable stops local delivery and revokes token even if deletion fails',
    () async {
      final a = ProfileSession('alice');
      await repository.enable(a, () => true);
      final id = gateway.writes.single.$2;
      final events = <PushEvent>[];
      final sub = repository.events(a, () => true).listen(events.add);
      addTearDown(sub.cancel);
      gateway.failRemoval = true;
      await expectLater(repository.disable(a), throwsStateError);
      gateway.received.add(payload('alice', id));
      gateway.changes.add('ignored');
      await flush();
      expect(events, isEmpty);
      expect(gateway.writes, hasLength(1));
      expect(gateway.rotations, 2);
      expect(prefs.getString('fcm_device_binding'), isNull);
    },
  );

  test(
    'logout begins deletion with A still authenticated and has a deadline',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final auth = FakeAuthRepository(
        currentUser: const UserProfile(uid: 'alice'),
      );
      final container = ProviderContainer(
        overrides: [
          firebaseReadyProvider.overrideWithValue(true),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
          notificationRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(auth.changes.close);
      addTearDown(container.dispose);
      final subscription = container.listen(authControllerProvider, (_, _) {});
      addTearDown(subscription.close);
      final a = container.read(profileSessionProvider)!;
      await repository.enable(
        a,
        () => identical(container.read(profileSessionProvider), a),
      );
      gateway.deletion = Completer<void>();
      final logout = container.read(authControllerProvider.notifier).signOut();
      expect(gateway.removals.single.$1, 'alice');
      expect(auth.currentUser?.uid, 'alice');
      expect(container.read(profileSessionProvider), isNull);
      await logout.timeout(const Duration(seconds: 4));
      expect(auth.currentUser, isNull);
      expect(subscription.read(), SessionMode.signedOut);
      gateway.deletion!.complete();
    },
  );
}
