import 'package:ems/features/notifications/domain/entities/notification_models.dart';

/// Platform notification boundary. Domain/data code depends on this abstraction,
/// while the Awesome Notifications implementation stays in presentation.
abstract class LocalNotificationGateway {
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    required AppNotificationType type,
  });
}
