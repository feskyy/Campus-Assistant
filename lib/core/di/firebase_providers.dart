import 'package:campus_assistant/core/di/preferences_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/data/user_repository.dart';
import 'package:campus_assistant/core/data/notification_repository.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final userRepositoryProvider = Provider<UserRepository>(
  (ref) => FirebaseUserRepository(),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => FirebaseNotificationRepository(ref.watch(sharedPreferencesProvider)),
);

final _profileNameProvider =
    StreamProvider.autoDispose<({ProfileSession session, String? name})>((ref) {
      final session = ref.watch(profileSessionProvider);
      if (session == null) return const Stream.empty();
      return ref
          .watch(userRepositoryProvider)
          .watchName(session.uid)
          .map((name) => (session: session, name: name));
    });

final displayProfileProvider = Provider.autoDispose<UserProfile?>((ref) {
  final auth = ref.watch(authProfileProvider);
  final session = ref.watch(profileSessionProvider);
  if (auth == null || auth.uid != session?.uid) return null;
  final entry = ref.watch(_profileNameProvider).value;
  final name = identical(entry?.session, session) ? entry?.name : null;
  if (name == null) return auth;
  return UserProfile(uid: auth.uid, email: auth.email, displayName: name);
});

bool get androidPushSupported =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
