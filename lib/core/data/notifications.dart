import 'dart:async';

import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/domain/notification_repository.dart';
import 'package:campus_assistant/core/router/push_destination.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final _notificationSession = Provider<ProfileSession?>((ref) {
  if (!androidPushSupported || !ref.watch(firebaseReadyProvider)) return null;
  ref.listen(profileSessionProvider, (previous, next) {
    if (previous != null && !identical(previous, next)) {
      unawaited(
        ref
            .read(notificationRepositoryProvider)
            .disable(previous)
            .catchError((Object _) {}),
      );
    }
  });
  if (ref.watch(authControllerProvider) != SessionMode.authenticated) {
    return null;
  }
  final session = ref.watch(profileSessionProvider);
  final settings = ref.watch(appSettingsProvider);
  return settings.notificationsEnabled &&
          settings.notificationsOwner == session?.uid
      ? session
      : null;
});

final _notificationEvents =
    StreamProvider<({ProfileSession session, PushEvent event})>((ref) {
      final session = ref.watch(_notificationSession);
      if (session == null) return const Stream.empty();
      bool isCurrent() =>
          ref.mounted && identical(ref.read(_notificationSession), session);
      return ref
          .watch(notificationRepositoryProvider)
          .events(session, isCurrent)
          .where((_) => isCurrent())
          .map((event) => (session: session, event: event));
    });

final notificationMessagesProvider = Provider<AsyncValue<String?>>((ref) {
  final session = ref.watch(_notificationSession);
  return ref.watch(_notificationEvents).whenData((entry) {
    final event = entry.event;
    return identical(entry.session, session) &&
            !event.opened &&
            event.text?.isNotEmpty == true
        ? event.text
        : null;
  });
});

final notificationRoutesProvider = Provider<AsyncValue<PushDestination?>>((
  ref,
) {
  final session = ref.watch(_notificationSession);
  return ref.watch(_notificationEvents).whenData((entry) {
    final event = entry.event;
    return identical(entry.session, session) && event.opened
        ? PushDestination.fromData(event.data)
        : null;
  });
});
