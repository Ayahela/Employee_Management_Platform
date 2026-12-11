import 'package:ems/features/notifications/domain/entities/notification_models.dart';

class DashboardActivity {
  final String type;
  final String message;
  final DateTime date;
  const DashboardActivity(this.type, this.message, this.date);
}

class EmployeeDashboardData {
  final int presentDays;
  final int lateDays;
  final int absentDays;
  final double leaveTotal;
  final double leaveUsed;
  final bool hasLeaveBalance;
  final int pendingLeaveRequests;
  final double? currentMonthNetSalary;
  final String? salaryStatus;
  final double monthBonuses;
  final double monthDeductions;
  final double? performanceScore;
  final List<(DateTime, String)> upcomingHolidays;
  final List<AppNotificationItem> recentNotifications;
  final List<DashboardActivity> recentActivities;

  const EmployeeDashboardData({
    required this.presentDays,
    required this.lateDays,
    required this.absentDays,
    required this.leaveTotal,
    required this.leaveUsed,
    required this.hasLeaveBalance,
    required this.pendingLeaveRequests,
    required this.currentMonthNetSalary,
    required this.salaryStatus,
    required this.monthBonuses,
    required this.monthDeductions,
    required this.performanceScore,
    required this.upcomingHolidays,
    required this.recentNotifications,
    required this.recentActivities,
  });

  double get leaveRemaining => (leaveTotal - leaveUsed).clamp(0, double.infinity).toDouble();
}
