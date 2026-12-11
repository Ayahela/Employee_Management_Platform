import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/features/notifications/domain/repositories/notification_repository.dart';

class NotificationUseCases {
  const NotificationUseCases(this._repository);
  final NotificationRepository _repository;

  Future<List<AppNotificationItem>> getNotifications({int? limit}) => _repository.getNotifications(limit: limit);
  Future<List<AppNotificationItem>> getRecentNotifications(int limit) => _repository.getRecentNotifications(limit);
  Future<int> getUnreadCount() => _repository.getUnreadCount();
  Future<void> syncNewNotifications() => _repository.syncNewNotifications();
  Future<void> markAsRead(int notificationId) => _repository.markAsRead(notificationId);
  Future<void> markAllAsRead() => _repository.markAllAsRead();
  Future<void> deleteForCurrentUser(int notificationId) => _repository.deleteForCurrentUser(notificationId);
  Future<void> addForEmployee({required int userId, required String category, required String message}) =>
      _repository.addForEmployee(userId: userId, category: category, message: message);
}
