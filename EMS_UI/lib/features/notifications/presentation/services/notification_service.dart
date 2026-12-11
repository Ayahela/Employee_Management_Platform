import 'package:ems/features/notifications/presentation/models/notification_type_presentation.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/features/notifications/domain/services/local_notification_gateway.dart';

class NotificationService implements LocalNotificationGateway {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String payrollChannel = 'ems_payroll_channel';
  static const String attendanceChannel = 'ems_attendance_channel';
  static const String leaveChannel = 'ems_leave_channel';
  static const String announcementsChannel = 'ems_announcements_channel';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await AwesomeNotifications().initialize(
        null, // Uses default app icon
        [
          NotificationChannel(
            channelGroupKey: 'ems_channel_group',
            channelKey: payrollChannel,
            channelName: 'Payroll & Salary Notifications',
            channelDescription: 'Notifications for salary, bonuses, deductions, and payslips',
            defaultColor: const Color(0xFF0D47A1),
            ledColor: Colors.blue,
            importance: NotificationImportance.High,
            channelShowBadge: true,
          ),
          NotificationChannel(
            channelGroupKey: 'ems_channel_group',
            channelKey: attendanceChannel,
            channelName: 'Attendance & Check-in Reminders',
            channelDescription: 'Reminders for check-in, check-out, and late alerts',
            defaultColor: const Color(0xFF0D47A1),
            importance: NotificationImportance.High,
            channelShowBadge: true,
          ),
          NotificationChannel(
            channelGroupKey: 'ems_channel_group',
            channelKey: leaveChannel,
            channelName: 'Leave Requests & Approvals',
            channelDescription: 'Status updates on your submitted leave requests',
            defaultColor: const Color(0xFF0D47A1),
            importance: NotificationImportance.High,
            channelShowBadge: true,
          ),
          NotificationChannel(
            channelGroupKey: 'ems_channel_group',
            channelKey: announcementsChannel,
            channelName: 'Company & Department Announcements',
            channelDescription: 'Announcements, manager messages, and contract alerts',
            defaultColor: const Color(0xFF0D47A1),
            importance: NotificationImportance.High,
            channelShowBadge: true,
          ),
        ],
        channelGroups: [
          NotificationChannelGroup(
            channelGroupKey: 'ems_channel_group',
            channelGroupName: 'EMS Notifications',
          ),
        ],
        debug: false,
      );

      _initialized = true;

      final isAllowed = await AwesomeNotifications().isNotificationAllowed();
      if (!isAllowed) {
        await AwesomeNotifications().requestPermissionToSendNotifications();
      }
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }
  }

  @override
  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    required AppNotificationType type,
  }) async {
    String channelKey = announcementsChannel;
    switch (type) {
      case AppNotificationType.payrollNotification:
      case AppNotificationType.bonusDeduction:
        channelKey = payrollChannel;
        break;
      case AppNotificationType.attendanceReminder:
      case AppNotificationType.lateArrivalAlert:
      case AppNotificationType.absenceNotification:
        channelKey = attendanceChannel;
        break;
      case AppNotificationType.leaveStatus:
        channelKey = leaveChannel;
        break;
      case AppNotificationType.companyAnnouncement:
      case AppNotificationType.departmentNotification:
      case AppNotificationType.managerMessage:
      case AppNotificationType.contractExpiration:
      case AppNotificationType.performanceUpdate:
      case AppNotificationType.goalUpdate:
      case AppNotificationType.improvementPlan:
      case AppNotificationType.general:
        channelKey = announcementsChannel;
        break;
    }

    try {
      await AwesomeNotifications().createNotification(
        content: NotificationContent(
          id: id,
          channelKey: channelKey,
          title: title,
          body: body,
          notificationLayout: NotificationLayout.Default,
          color: type.color,
        ),
      );
    } catch (e) {
      debugPrint('Error triggering awesome notification: $e');
    }
  }

  // 1. Leave Status Notification
  Future<void> showLeaveStatusNotification({
    required String leaveType,
    required String status,
    String? reason,
  }) async {
    final title = 'Leave Request $status';
    final noteStr = reason != null && reason.isNotEmpty ? ' Note: $reason' : '';
    final body = 'Your $leaveType leave request has been $status.$noteStr';
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      type: AppNotificationType.leaveStatus,
    );
  }

  // 2. Attendance Reminder
  Future<void> showAttendanceReminderNotification({String? customMessage}) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '⏰ Attendance Reminder',
      body: customMessage ?? "Good morning! Don't forget to check in for your workday in EMS.",
      type: AppNotificationType.attendanceReminder,
    );
  }

  // 3. Late Arrival Alert
  Future<void> showLateArrivalAlert({required int lateMinutes}) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '⚠️ Late Arrival Alert',
      body: 'You checked in $lateMinutes minutes past the official grace period today.',
      type: AppNotificationType.lateArrivalAlert,
    );
  }

  // 4. Absence Notification
  Future<void> showAbsenceNotification({required String dateStr}) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '🚨 Absence Recorded',
      body: 'An absence was recorded on $dateStr. If this is an error, please contact HR.',
      type: AppNotificationType.absenceNotification,
    );
  }

  // 5. Payroll Notification
  Future<void> showPayrollNotification({
    required String period,
    required double netSalary,
    required String currency,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '💰 Payroll Processed',
      body: 'Your net salary for $period (${netSalary.toStringAsFixed(0)} $currency) has been processed and your payslip is ready.',
      type: AppNotificationType.payrollNotification,
    );
  }

  // 6. Bonus & Deduction Notification
  Future<void> showBonusDeductionNotification({
    required String type, // "Bonus" or "Deduction"
    required double amount,
    required String currency,
    required String reason,
  }) async {
    final isBonus = type.toLowerCase() == 'bonus';
    final title = isBonus ? '🎉 Bonus Awarded' : '📉 Deduction Notice';
    final body = isBonus
        ? 'A bonus of ${amount.toStringAsFixed(0)} $currency was added: $reason'
        : 'A deduction of ${amount.toStringAsFixed(0)} $currency was applied: $reason';

    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: title,
      body: body,
      type: AppNotificationType.bonusDeduction,
    );
  }

  // 7. Company Announcement
  Future<void> showCompanyAnnouncement({
    required String title,
    required String message,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '📢 Company Announcement: $title',
      body: message,
      type: AppNotificationType.companyAnnouncement,
    );
  }

  // 8. Department Notification
  Future<void> showDepartmentNotification({
    required String deptName,
    required String message,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '🏢 $deptName Department Notice',
      body: message,
      type: AppNotificationType.departmentNotification,
    );
  }

  // 9. Manager Message
  Future<void> showManagerMessage({
    required String managerName,
    required String message,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '✉️ Message from $managerName',
      body: message,
      type: AppNotificationType.managerMessage,
    );
  }

  // 10. Contract Expiration Reminder
  Future<void> showContractExpirationReminder({
    required int daysLeft,
    required String expiryDate,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
      title: '📜 Contract Expiration Reminder',
      body: 'Your employment contract expires in $daysLeft days (on $expiryDate). Please contact HR for renewal details.',
      type: AppNotificationType.contractExpiration,
    );
  }
}
