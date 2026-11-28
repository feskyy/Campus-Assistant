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

final authProfileProvider = NotifierProvider<AuthProfile, UserProfile?>(
  AuthProfile.new,
);

class AuthProfile extends Notifier<UserProfile?> {
  @override
  UserProfile? build() {
    if (!ref.watch(firebaseReadyProvider)) return null;
    final repository = ref.watch(authRepositoryProvider);
    ref.listen(authUserChangesProvider, (_, next) {
      // Only a user event can replace the last known profile.
      if (next case AsyncData(:final value, isLoading: false)) state = value;
    });
    return switch (ref.read(authUserChangesProvider)) {
      AsyncData(:final value, isLoading: false) => value,
      _ => repository.currentUser,
    };
  }
}

final authUserIdProvider = Provider<String?>(
  (ref) => ref.watch(authProfileProvider.select((user) => user?.uid)),
);
