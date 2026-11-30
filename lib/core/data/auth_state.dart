import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum SessionMode { signedOut, demo, authenticated }

final authControllerProvider = NotifierProvider<AuthController, SessionMode>(
  AuthController.new,
);

class AuthController extends Notifier<SessionMode> {
  @override
  SessionMode build() {
    if (!ref.watch(firebaseReadyProvider)) return SessionMode.signedOut;
    ref.listen(authProfileProvider, (_, user) {
      if (user != null) {
        state = SessionMode.authenticated;
      } else if (state != SessionMode.demo) {
        state = SessionMode.signedOut;
      }
    });
    return ref.read(authProfileProvider) == null
        ? SessionMode.signedOut
        : SessionMode.authenticated;
  }

  void enterDemo() => state = SessionMode.demo;
  Future<void> signOut() async {
    if (ref.read(firebaseReadyProvider)) {
      final session = ref.read(authProfileStateProvider.notifier);
      final profileSession = ref.read(profileSessionProvider);
      final uid = profileSession?.uid;
      session.endSession();
      final cleanup = androidPushSupported && profileSession != null
          ? Future<void>.sync(
              () => ref
                  .read(notificationRepositoryProvider)
                  .disable(profileSession),
            )
          : null;
      if (cleanup != null) {
        try {
          await cleanup.timeout(const Duration(seconds: 2));
        } catch (_) {
          // Device cleanup is best-effort. The active session is already closed.
        }
      }
      try {
        await ref.read(authRepositoryProvider).signOut();
      } catch (_) {
        if (ref.mounted) session.restoreAfterFailedSignOut(uid);
        rethrow;
      }
    }
    state = SessionMode.signedOut;
  }
}
