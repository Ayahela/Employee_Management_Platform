import 'package:ems/features/notifications/domain/entities/notification_models.dart';

abstract class NotificationRepository {
  Future<List<AppNotificationItem>> getNotifications({int? limit});
  Future<List<AppNotificationItem>> getRecentNotifications(int limit);
  Future<int> getUnreadCount();
  Future<void> syncNewNotifications();
  Future<void> markAsRead(int notificationId);
  Future<void> markAllAsRead();
  Future<void> deleteForCurrentUser(int notificationId);
  Future<void> addForEmployee({required int userId, required String category, required String message});
}
