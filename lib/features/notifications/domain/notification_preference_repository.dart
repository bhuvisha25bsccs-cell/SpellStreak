import '../../auth/domain/auth_account.dart';
import 'notification_preferences.dart';

abstract interface class NotificationPreferenceRepository {
  Future<NotificationPreferences> loadForChild({
    required AuthAccount requester,
    required String targetChildId,
  });
  Future<void> saveForChild({
    required AuthAccount guardian,
    required String targetChildId,
    required NotificationPreferences preferences,
  });
  Future<Map<String, NotificationPreferences>> linkedPreferences(
    AuthAccount guardian,
  );
}

class NotificationPermissionException implements Exception {
  const NotificationPermissionException(this.message);

  final String message;

  @override
  String toString() => message;
}
