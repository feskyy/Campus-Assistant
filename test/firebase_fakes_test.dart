import 'package:campus_assistant/core/data/auth_state.dart';

import 'dart:async';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/di/sync_providers.dart';
import 'package:campus_assistant/features/home/presentation/home_screen.dart';
import 'package:campus_assistant/core/data/firebase_services.dart';
import 'package:campus_assistant/core/data/notifications.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:campus_assistant/features/profile/presentation/profile_screen.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'auth_fake_test.dart' show FakeAuthRepository, RecordingSyncRepository;
import 'image_test_support.dart';

class FakeUserRepository implements UserRepository {
  final names = <String, String>{};
  final watches = <String>[];
  final cancellations = <String>[];
  final _updates = StreamController<({String uid, String name})>.broadcast();
  Completer<void>? write;

  Future<void> close() => _updates.close();

  @override
  Stream<String?> watchName(String uid) => Stream.multi((output) {
    watches.add(uid);
    output.add(names[uid]);
    final subscription = _updates.stream
        .where((update) => update.uid == uid)
        .listen((update) => output.add(update.name));
    output.onCancel = () {
      cancellations.add(uid);
      return subscription.cancel();
    };
  });

  @override
  Future<void> updateName(
    String uid,
    String value, {
    required bool Function() isSessionCurrent,
  }) async {
    if (write case final pending?) await pending.future;
    if (!isSessionCurrent()) throw ProfileNameFailure.sessionEnded;
    names[uid] = value;
    _updates.add((uid: uid, name: value));
  }
}

class FakeNotificationRepository implements NotificationRepository {
  final controller = StreamController<PushEvent>.broadcast();
  final List<String> owners = [];
  bool enabled = false;

  @override
  Future<void> enable(ProfileSession session, bool Function() isCurrent) async {
    enabled = true;
  }

  @override
  Future<void> disable(ProfileSession session) async {
    enabled = false;
  }

  @override
  Stream<PushEvent> events(ProfileSession session, bool Function() isCurrent) {
    owners.add(session.uid);
    return controller.stream;
  }
}

class SignedInController extends AuthController {
  @override
  SessionMode build() => SessionMode.authenticated;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('fake user repository updates profile without Firebase', () async {
    final repository = FakeUserRepository();
    addTearDown(repository.close);
    await repository.updateName(
      'alice',
      'New name',
      isSessionCurrent: () => true,
    );
    expect(repository.names['alice'], 'New name');
    expect(await repository.watchName('alice').first, 'New name');
  });
  testWidgets(
    'saving a focused name safely closes the dialog and updates profile',
    (tester) async {
      SharedPreferences.setMockInitialValues({'locale_code': 'en'});
      final prefs = await SharedPreferences.getInstance();
      final repository = FakeUserRepository();
      final auth = FakeAuthRepository(
        currentUser: const UserProfile(
          uid: 'alice',
          displayName: 'Alice',
          email: 'alice@example.test',
        ),
      );
      addTearDown(repository.close);
      addTearDown(auth.changes.close);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            firebaseReadyProvider.overrideWithValue(true),
            authRepositoryProvider.overrideWithValue(auth),
            userSyncRepositoryProvider.overrideWithValue(
              RecordingSyncRepository(),
            ),
            clockProvider.overrideWith(
              (ref) => Stream.value(DateTime(2026, 10, 12)),
            ),
            userRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            locale: Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Stack(
              children: [
                Offstage(offstage: true, child: HomeScreen()),
                ProfileScreen(),
              ],
            ),
          ),
        ),
      );
      await settleCampus(tester);

      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      final field = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(field, '  Updated name  ');
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(tester.takeException(), isNull);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(repository.names['alice'], 'Updated name');
      expect(find.text('Updated name'), findsWidgets);
      expect(
        find.textContaining('Updated name', skipOffstage: false),
        findsNWidgets(2),
      );
      expect(repository.watches, ['alice']);

      repository.write = Completer<void>();
      await tester.tap(find.text('Edit name'));
      await tester.pumpAndSettle();
      await tester.enterText(field, 'Late name');
      await tester.tap(find.widgetWithText(TextButton, 'Save'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      final edit = find.widgetWithText(TextButton, 'Edit name');
      expect(tester.widget<TextButton>(edit).onPressed, isNull);
      await tester.pump(const Duration(seconds: 10));
      await tester.pump();
      expect(tester.widget<TextButton>(edit).onPressed, isNotNull);
      expect(
        find.textContaining('still awaiting confirmation'),
        findsOneWidget,
      );
      repository.write!.complete();
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Late name', skipOffstage: false),
        findsNWidgets(2),
      );
      expect(repository.watches, ['alice']);

      auth.emitUser(const UserProfile(uid: 'bob', displayName: 'Bob'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Bob', skipOffstage: false), findsNWidgets(2));
      expect(
        find.textContaining('Late name', skipOffstage: false),
        findsNothing,
      );
      expect(repository.watches, ['alice', 'bob']);
      expect(repository.cancellations, ['alice']);
      auth.emitUser(null);
      await tester.pumpAndSettle();
      expect(repository.cancellations, ['alice', 'bob']);
      await tester.pumpWidget(const SizedBox());
      expect(tester.takeException(), isNull);
    },
  );
  test('notification providers use fakes and enforce owner setting', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    SharedPreferences.setMockInitialValues({
      'notifications_enabled': true,
      'notifications_owner': 'alice',
    });
    final prefs = await SharedPreferences.getInstance();
    final repository = FakeNotificationRepository();
    final auth = FakeAuthRepository(
      currentUser: const UserProfile(uid: 'alice'),
    );
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseReadyProvider.overrideWithValue(true),
        authRepositoryProvider.overrideWithValue(auth),
        authControllerProvider.overrideWith(SignedInController.new),
        userSyncRepositoryProvider.overrideWithValue(RecordingSyncRepository()),
        notificationRepositoryProvider.overrideWithValue(repository),
      ],
    );
    final messages = container.listen(notificationMessagesProvider, (_, _) {});
    final routes = container.listen(notificationRoutesProvider, (_, _) {});
    await container.pump();
    repository.controller.add((data: {}, text: 'Test message', opened: false));
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(messages.read().value, 'Test message');
    expect(routes.read().value, isNull);
    repository.controller.add((
      data: {'route': 'news', 'id': 'n1'},
      text: null,
      opened: true,
    ));
    await Future<void>.delayed(Duration.zero);
    await container.pump();
    expect(routes.read().value?.pathParameters, {'id': 'n1'});
    expect(messages.read().value, isNull);
    final session = container.read(profileSessionProvider)!;
    await repository.enable(session, () => true);
    await repository.disable(session);
    expect(repository.enabled, isFalse);
    expect(repository.owners.toSet(), {'alice'});
    routes.close();
    messages.close();
    container.dispose();
    await repository.controller.close();
    await auth.changes.close();
  });
}
