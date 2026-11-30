import 'auth_repository.dart';

typedef PushEvent = ({Map<String, Object?> data, String? text, bool opened});

abstract interface class NotificationRepository {
  Future<void> enable(ProfileSession session, bool Function() isCurrent);
  Future<void> disable(ProfileSession session);
  Stream<PushEvent> events(ProfileSession session, bool Function() isCurrent);
}
