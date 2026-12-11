import 'package:ems/features/notifications/domain/entities/notification_models.dart';

/// Converts the notifications table row format into a domain notification.
class NotificationMapper {
  static AppNotificationType _typeFromCategory(String value) {
    final category = value.trim().toLowerCase();
    if (category.contains('bonus') || category.contains('deduction')) return AppNotificationType.bonusDeduction;
    if (category.contains('payroll') || category.contains('salary')) return AppNotificationType.payrollNotification;
    if (category.contains('late')) return AppNotificationType.lateArrivalAlert;
    if (category.contains('absence') || category == 'absent') return AppNotificationType.absenceNotification;
    if (category.contains('attendance') || category == 'check_in' || category == 'check_out') return AppNotificationType.attendanceReminder;
    if (category.contains('leave') || category.contains('early_departure')) return AppNotificationType.leaveStatus;
    if (category.contains('goal')) return AppNotificationType.goalUpdate;
    if (category.contains('improvement')) return AppNotificationType.improvementPlan;
    if (category.contains('manager_feedback')) return AppNotificationType.performanceUpdate;
    if (category.contains('performance') || category.contains('evaluation') || category.contains('rating')) return AppNotificationType.performanceUpdate;
    if (category.contains('manager')) return AppNotificationType.managerMessage;
    if (category.contains('department')) return AppNotificationType.departmentNotification;
    if (category.contains('announcement')) return AppNotificationType.companyAnnouncement;
    if (category.contains('contract')) return AppNotificationType.contractExpiration;
    return AppNotificationType.general;
  }

  static AppNotificationItem fromRow(Map<String, dynamic> row) {
    final category = '${row['category'] ?? row['type'] ?? 'general'}';
    final type = _typeFromCategory(category);
    final createdAt = DateTime.tryParse('${row['created_at'] ?? ''}') ?? DateTime.now();
    final title = '${row['title'] ?? ''}'.trim();
    final message = '${row['message'] ?? row['body'] ?? ''}';

    return AppNotificationItem(
      id: (row['notification_id'] as num?)?.toInt() ?? 0,
      userId: (row['user_id'] as num?)?.toInt() ?? 0,
      title: title.isNotEmpty ? title : type.displayName,
      body: message,
      type: type,
      isRead: (row['is_read'] as num?)?.toInt() == 1 || row['is_read'] == true,
      createdAt: createdAt,
    );
  }
}
