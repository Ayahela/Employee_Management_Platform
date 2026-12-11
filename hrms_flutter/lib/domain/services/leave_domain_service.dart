import '../../core/constants/app_constants.dart';
import '../../core/utils/date_time_utils.dart';
import '../entities/employee.dart';
import '../entities/leave_request.dart';

class LeaveDomainService {
  const LeaveDomainService();

  bool isEmployeeLeave(LeaveRequest leave, Employee employee) =>
      leave.employeeId != null
          ? leave.employeeId == employee.storageKey
          : leave.name == employee.name;

  bool approvedLeaveOn(
    Employee employee,
    DateTime day,
    List<LeaveRequest> leaves,
  ) {
    final targetDay = dateOnly(day);
    return leaves.any(
      (l) =>
          l.status == 'Approved' &&
          isEmployeeLeave(l, employee) &&
          !targetDay.isBefore(dateOnly(l.from)) &&
          !targetDay.isAfter(dateOnly(l.to)),
    );
  }

  /// Position in the balance list for a leave type, or null for types without a balance (Unpaid).
  static int? leaveBalanceIndex(String type) => switch (type) {
        'Annual' => 0,
        'Sick' => 1,
        'Emergency' => 2,
        _ => null,
      };

  String? validateLeave({
    required Employee employee,
    required String type,
    required DateTime from,
    required DateTime to,
    required DateTime now,
    required List<LeaveRequest> existingLeaves,
    required Set<String> holidayKeys,
    Set<int> weekendDays = const {DateTime.friday, DateTime.saturday},
    required List<int> employeeBalance,
  }) {
    if (to.isBefore(from)) {
      return 'End date must be on or after the start date.';
    }
    if (from.isBefore(dateOnly(now))) {
      return 'Leave cannot start in the past. Choose today or a later date.';
    }
    final days = workingDaysBetween(from, to, holidayKeys: holidayKeys, weekendDays: weekendDays);
    if (days == 0) {
      return 'The selected dates are only weekend days or company holidays.';
    }
    for (final l in existingLeaves) {
      if (!isEmployeeLeave(l, employee) || l.status == 'Rejected') continue;
      if (!from.isAfter(l.to) && !to.isBefore(l.from)) {
        return 'Overlaps a ${l.status.toLowerCase()} request (${formatDate(l.from)} to ${formatDate(l.to)}).';
      }
    }
    final weeklyProblem = _weeklyLimitProblem(
      employee: employee,
      from: from,
      to: to,
      existingLeaves: existingLeaves,
    );
    if (weeklyProblem != null) return weeklyProblem;

    final idx = leaveBalanceIndex(type);
    if (idx != null) {
      final left = employeeBalance[idx];
      if (days > left) {
        return 'Not enough $type leave: $left day(s) left, $days requested.';
      }
    }
    return null;
  }

  String? _weeklyLimitProblem({
    required Employee employee,
    required DateTime from,
    required DateTime to,
    required List<LeaveRequest> existingLeaves,
  }) {
    var week = DateTime(from.year, from.month, from.day - from.weekday % 7);
    while (!week.isAfter(to)) {
      final weekEnd = DateTime(week.year, week.month, week.day + 6);
      final used = existingLeaves
          .where(
            (l) =>
                isEmployeeLeave(l, employee) &&
                l.status != 'Rejected' &&
                !l.from.isAfter(weekEnd) &&
                !l.to.isBefore(week),
          )
          .length;
      if (used >= AppConstants.maxLeaveRequestsPerWeek) {
        return 'Only ${AppConstants.maxLeaveRequestsPerWeek} leave requests are allowed per week. ${employee.name} already has $used in the week starting ${formatDate(week)}.';
      }
      week = DateTime(week.year, week.month, week.day + 7);
    }
    return null;
  }

  String leaveImpact({
    required LeaveRequest leave,
    required Employee? employee,
    required List<int>? employeeBalance,
    required Set<String> holidayKeys,
    Set<int> weekendDays = const {DateTime.friday, DateTime.saturday},
  }) {
    final idx = leaveBalanceIndex(leave.type);
    if (idx == null) return 'Unpaid leave does not use the leave balance.';
    if (employee == null || employeeBalance == null) return '';
    final left = employeeBalance[idx];
    final days = leave.daysWithHolidays(holidayKeys, weekendDays: weekendDays);
    return 'Approving takes $days day(s) from the ${leave.type.toLowerCase()} balance: $left → ${left - days} day(s) left.';
  }
}
