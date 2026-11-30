import 'dart:async';
import 'dart:convert';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/data/firebase_services.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/di/storage_providers.dart';
import 'package:campus_assistant/core/di/sync_providers.dart';
import 'package:campus_assistant/core/di/task_providers.dart';
import 'package:campus_assistant/core/domain/auth_repository.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:campus_assistant/core/domain/user_sync_repository.dart';
import 'package:campus_assistant/features/tasks/data/local_task_repository.dart';
import 'package:campus_assistant/features/tasks/domain/personal_task.dart';
import 'package:campus_assistant/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'image_test_support.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.currentUser});

  @override
  UserProfile? currentUser;
  int subscriptions = 0;
  int cancellations = 0;
  late final changes = StreamController<UserProfile?>.broadcast(
    onListen: () => subscriptions++,
    onCancel: () => cancellations++,
  );

  @override
  Stream<UserProfile?> watchUser() => changes.stream;

  void emitUser(UserProfile? user) {
    currentUser = user;
    changes.add(user);
  }

  final List<List<String>> calls = [];
  bool fail = false;
  @override
  Future<void> signIn(String email, String password) async {
    calls.add(['login', email, password]);
    if (fail) {
      throw StateError('Ошибка тестового входа');
    }
  }

  @override
  Future<void> register(String name, String email, String password) async {
    calls.add(['register', name, email, password]);
  }

  @override
  Future<void> google() async {}
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {
    calls.add(['logout']);
    emitUser(null);
  }
}

class RecordingSyncRepository implements UserSyncRepository {
  final reads = <String>[];

  @override
  Future<UserSnapshot?> read(String uid) async {
    reads.add(uid);
    return null;
  }

  @override
  Future<UserSnapshot> saveIfNewer(String uid, UserSnapshot snapshot) async =>
      snapshot;
}

class RecordingNotificationRepository implements NotificationRepository {
  final owners = <String>[];

  @override
  Stream<PushEvent> events(ProfileSession session, bool Function() isCurrent) {
    owners.add(session.uid);
    return const Stream.empty();
  }

  @override
  Future<void> enable(
    ProfileSession session,
    bool Function() isCurrent,
  ) async {}

  @override
  Future<void> disable(ProfileSession session) async {}
}

void main() {
  const alice = UserProfile(
    uid: 'alice',
    displayName: 'Alice',
    email: 'alice@example.test',
  );
  const bob = UserProfile(uid: 'bob', email: 'bob@example.test');

  test(
    'restored session and UID are available before the stream emits',
    () async {
      final repository = FakeAuthRepository(currentUser: alice);
      final container = ProviderContainer(
        overrides: [
          firebaseReadyProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(repository),
        ],
      );
      addTearDown(repository.changes.close);
      addTearDown(container.dispose);
      expect(container.read(authUserChangesProvider).isLoading, isTrue);
      expect(container.read(authControllerProvider), SessionMode.authenticated);
      expect(container.read(authProfileProvider), same(alice));
      expect(container.read(authUserIdProvider), 'alice');
      expect(container.read(tasksOwnerProvider), 'user:alice');
      expect(repository.subscriptions, 1);
    },
  );

  testWidgets(
    'auth stream drives redirect and keeps account data during errors',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'notifications_enabled': true,
        'notifications_owner': 'alice',
      });
      final prefs = await SharedPreferences.getInstance();
      final store = MemoryLocalStore();
      final repository = FakeAuthRepository();
      final sync = RecordingSyncRepository();
      final notifications = RecordingNotificationRepository();
      for (final user in [alice, bob]) {
        final uid = user.uid;
        await LocalTaskRepository(
          store: store,
          owner: 'user:$uid',
        ).save([PersonalTask(id: uid, title: 'Task for $uid')]);
        await store.write(
          'sync_local:$uid',
          jsonEncode(
            UserSnapshot(
              group: 'Group $uid',
              favorites: {'news:$uid'},
              updatedAt: DateTime.utc(2026),
            ).toJson(),
          ),
        );
      }
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          localStoreProvider.overrideWithValue(store),
          firebaseReadyProvider.overrideWithValue(true),
          authRepositoryProvider.overrideWithValue(repository),
          userSyncRepositoryProvider.overrideWithValue(sync),
          notificationRepositoryProvider.overrideWithValue(notifications),
        ],
      );
      addTearDown(repository.changes.close);
      addTearDown(() {
        container.dispose();
        expect(repository.cancellations, repository.subscriptions);
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const CampusAssistantApp(),
        ),
      );
      final router = container.read(routerProvider);
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.byType(LoginScreen), findsOneWidget);

      repository.emitUser(alice);
      await settleCampus(tester);
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(find.text('Добро пожаловать, Alice!'), findsOneWidget);
      expect(container.read(authProfileProvider), same(alice));
      final tasks = container.read(taskRepositoryProvider);
      expect(tasks!.read().single.id, 'alice');
      expect(container.read(favoritesProvider), {'news:alice'});
      expect(container.read(appSettingsProvider).selectedGroup, 'Group alice');
      expect(notifications.owners.toSet(), {'alice'});
      final aliceNotificationRequests = List.of(notifications.owners);

      repository.emitUser(
        const UserProfile(uid: 'alice', displayName: 'Renamed'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Добро пожаловать, Renamed!'), findsOneWidget);
      expect(container.read(taskRepositoryProvider), same(tasks));
      expect(sync.reads, ['alice']);
      expect(repository.subscriptions, 1);

      repository.changes.addError(StateError('temporary auth stream failure'));
      await tester.pump();
      expect(container.read(authUserChangesProvider).hasError, isTrue);
      expect(container.read(authControllerProvider), SessionMode.authenticated);
      expect(container.read(authUserIdProvider), 'alice');
      expect(router.routeInformationProvider.value.uri.path, '/home');
      expect(container.read(taskRepositoryProvider), same(tasks));
      expect(container.read(favoritesProvider), {'news:alice'});
      expect(container.read(appSettingsProvider).selectedGroup, 'Group alice');

      container.invalidate(authUserChangesProvider);
      await tester.pump();
      expect(container.read(authUserChangesProvider).isLoading, isTrue);
      expect(container.read(authUserIdProvider), 'alice');
      expect(container.read(taskRepositoryProvider), same(tasks));
      expect(container.read(favoritesProvider), {'news:alice'});
      expect(sync.reads, ['alice']);
      expect(notifications.owners, aliceNotificationRequests);

      repository.emitUser(bob);
      await tester.pumpAndSettle();
      expect(container.read(authUserIdProvider), 'bob');
      expect(container.read(tasksOwnerProvider), 'user:bob');
      expect(container.read(taskRepositoryProvider)!.read().single.id, 'bob');
      expect(container.read(favoritesProvider), {'news:bob'});
      expect(container.read(appSettingsProvider).selectedGroup, 'Group bob');
      expect(find.text('Добро пожаловать, bob@example.test!'), findsOneWidget);
      expect(sync.reads, ['alice', 'bob']);
      expect(notifications.owners, aliceNotificationRequests);
      await container
          .read(appSettingsProvider.notifier)
          .setNotifications(true, owner: 'bob');
      await tester.pump();
      expect(notifications.owners, [...aliceNotificationRequests, 'bob']);
      expect(repository.subscriptions, 2);
      expect(repository.cancellations, 1);
      expect(tasks.read().single.id, 'alice');

      await container.read(authControllerProvider.notifier).signOut();
      await tester.pumpAndSettle();
      expect(repository.calls, [
        ['logout'],
      ]);
      expect(container.read(authControllerProvider), SessionMode.signedOut);
      expect(container.read(authUserIdProvider), isNull);
      expect(router.routeInformationProvider.value.uri.path, '/login');
      expect(find.byType(LoginScreen), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  for (final registration in [false, true]) {
    testWidgets('auth fake submission registration=$registration', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = FakeAuthRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            firebaseReadyProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      if (registration) {
        await tester.tap(find.widgetWithText(TextButton, 'Регистрация'));
        await tester.pumpAndSettle();
      }
      final fields = find.byType(TextFormField);
      final submit = find.widgetWithText(
        FilledButton,
        registration ? 'Создать аккаунт' : 'Войти',
      );
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.calls, isEmpty);
      if (registration) {
        await tester.enterText(fields.at(0), 'Студент');
      }
      await tester.enterText(
        fields.at(registration ? 1 : 0),
        'student@example.test',
      );
      await tester.enterText(fields.at(registration ? 2 : 1), 'secret1');
      if (registration) {
        await tester.enterText(fields.at(3), 'different');
        await tester.ensureVisible(submit);
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text('Пароли не совпадают'), findsOneWidget);
        expect(repository.calls, isEmpty);
        await tester.enterText(fields.at(3), 'secret1');
      }
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.calls, [
        registration
            ? ['register', 'Студент', 'student@example.test', 'secret1']
            : ['login', 'student@example.test', 'secret1'],
      ]);
      if (!registration) {
        repository.fail = true;
        await tester.tap(submit);
        await tester.pumpAndSettle();
        expect(find.text('Ошибка тестового входа'), findsOneWidget);
        expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      }
    });
  }
}
