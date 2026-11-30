import 'package:campus_assistant/core/data/firebase_services.dart'
    show FirebaseAuthRepository;
import 'package:campus_assistant/core/domain/auth_repository.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final firebaseReadyProvider = Provider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);

final authUserChangesProvider = StreamProvider<UserProfile?>((ref) {
  if (!ref.watch(firebaseReadyProvider)) return const Stream.empty();
  return ref.watch(authRepositoryProvider).watchUser();
});

/// Identity changes across sessions even when the same UID signs in again.
class ProfileSession {
  ProfileSession(this.uid);
  final String uid;
}

final authProfileStateProvider =
    NotifierProvider<
      AuthProfile,
      ({UserProfile? user, ProfileSession? session})
    >(AuthProfile.new);

final authProfileProvider = Provider<UserProfile?>(
  (ref) =>
      ref.watch(authProfileStateProvider.select((profile) => profile.user)),
);

final profileSessionProvider = Provider<ProfileSession?>(
  (ref) =>
      ref.watch(authProfileStateProvider.select((profile) => profile.session)),
);

class AuthProfile
    extends Notifier<({UserProfile? user, ProfileSession? session})> {
  @override
  ({UserProfile? user, ProfileSession? session}) build() {
    if (!ref.watch(firebaseReadyProvider)) return (user: null, session: null);
    final repository = ref.watch(authRepositoryProvider);
    ref.listen(authUserChangesProvider, (_, next) {
      // Only a user event can replace the last known profile.
      if (next case AsyncData(:final value, isLoading: false)) {
        final session = state.user?.uid == value?.uid
            ? state.session
            : value == null
            ? null
            : ProfileSession(value.uid);
        state = (user: value, session: session);
      }
    });
    final user = switch (ref.read(authUserChangesProvider)) {
      AsyncData(:final value, isLoading: false) => value,
      _ => repository.currentUser,
    };
    return (
      user: user,
      session: user == null ? null : ProfileSession(user.uid),
    );
  }

  bool isCurrent(ProfileSession session) =>
      ref.mounted && identical(state.session, session);

  void endSession() => state = (user: state.user, session: null);

  void restoreAfterFailedSignOut(String? formerUid) {
    if (state.session == null &&
        formerUid != null &&
        state.user?.uid == formerUid) {
      state = (user: state.user, session: ProfileSession(formerUid));
    }
  }
}

final authUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authProfileProvider.select((user) => user?.uid)),
);
