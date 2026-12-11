
enum AppNotificationType {
  leaveStatus,
  attendanceReminder,
  lateArrivalAlert,
  absenceNotification,
  payrollNotification,
  bonusDeduction,
  companyAnnouncement,
  departmentNotification,
  managerMessage,
  contractExpiration,
  performanceUpdate,
  goalUpdate,
  improvementPlan,
  general,
}

extension AppNotificationTypeExt on AppNotificationType {
  String get nameKey {
    switch (this) {
      case AppNotificationType.leaveStatus: return 'leave_status';
      case AppNotificationType.attendanceReminder: return 'attendance_reminder';
      case AppNotificationType.lateArrivalAlert: return 'late_arrival';
      case AppNotificationType.absenceNotification: return 'absence';
      case AppNotificationType.payrollNotification: return 'payroll';
      case AppNotificationType.bonusDeduction: return 'bonus_deduction';
      case AppNotificationType.companyAnnouncement: return 'company_announcement';
      case AppNotificationType.departmentNotification: return 'department_notification';
      case AppNotificationType.managerMessage: return 'manager_message';
      case AppNotificationType.contractExpiration: return 'contract_expiration';
      case AppNotificationType.performanceUpdate: return 'performance';
      case AppNotificationType.goalUpdate: return 'performance_goal';
      case AppNotificationType.improvementPlan: return 'improvement_plan';
      case AppNotificationType.general: return 'general';
    }
  }

  String get displayName {
    switch (this) {
      case AppNotificationType.leaveStatus: return 'Leave Status';
      case AppNotificationType.attendanceReminder: return 'Attendance Reminder';
      case AppNotificationType.lateArrivalAlert: return 'Late Arrival Alert';
      case AppNotificationType.absenceNotification: return 'Absence Notification';
      case AppNotificationType.payrollNotification: return 'Payroll Notification';
      case AppNotificationType.bonusDeduction: return 'Bonus & Deduction';
      case AppNotificationType.companyAnnouncement: return 'Company Announcement';
      case AppNotificationType.departmentNotification: return 'Department Notification';
      case AppNotificationType.managerMessage: return 'Manager Message';
      case AppNotificationType.contractExpiration: return 'Contract Expiration';
      case AppNotificationType.performanceUpdate: return 'Performance Update';
      case AppNotificationType.goalUpdate: return 'Performance Goal';
      case AppNotificationType.improvementPlan: return 'Improvement Plan';
      case AppNotificationType.general: return 'General';
    }
  }


}

class AppNotificationItem {
  final int id;
  final int userId;
  final String title;
  final String body;
  final AppNotificationType type;
  final bool isRead;
  final DateTime createdAt;

  const AppNotificationItem({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  AppNotificationItem copyWith({bool? isRead}) => AppNotificationItem(
    id: id,
    userId: userId,
    title: title,
    body: body,
    type: type,
    isRead: isRead ?? this.isRead,
    createdAt: createdAt,
  );


}
