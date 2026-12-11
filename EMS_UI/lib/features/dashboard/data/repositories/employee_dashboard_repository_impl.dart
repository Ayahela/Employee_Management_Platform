import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/dashboard/domain/entities/employee_dashboard_data.dart';
import 'package:ems/features/notifications/domain/repositories/notification_repository.dart';
import 'package:ems/features/dashboard/domain/repositories/employee_dashboard_repository.dart';

class EmployeeDashboardRepositoryImpl implements EmployeeDashboardRepository {
  EmployeeDashboardRepositoryImpl(this._db, this._notifications);

  final EmsDb _db;
  final NotificationRepository _notifications;

  @override
  Future<EmployeeDashboardData> load() async {
    final now = DateTime.now();
    final from = isoDate(DateTime(now.year, now.month, 1));
    final to = isoDate(DateTime(now.year, now.month + 1, 1));
    final period = periodOf(now);

    final results = await Future.wait([
      _db.query(
        '''SELECT
             SUM(CASE WHEN status IN ('Present', 'Late') THEN 1 ELSE 0 END) AS present_days,
             SUM(CASE WHEN status = 'Late' OR late_minutes > 0 THEN 1 ELSE 0 END) AS late_days,
             SUM(CASE WHEN lower(trim(COALESCE(status, ''))) = 'absent' THEN 1 ELSE 0 END) AS absent_days
           FROM attendance WHERE user_id = ? AND work_date >= ? AND work_date < ?''',
        [Session.userId, from, to],
      ),
      _db.query(
        '''SELECT COUNT(*) AS balance_rows,
                  COALESCE(SUM(total_days), 0) AS total_days,
                  COALESCE(SUM(used_days), 0) AS used_days
           FROM leave_balances WHERE user_id = ? AND year = ?''',
        [Session.userId, now.year],
      ),
      _db.query(
        '''SELECT (
             (SELECT COUNT(*) FROM leave_requests
              WHERE user_id = ? AND lower(status) = 'pending')
             +
             (SELECT COUNT(*) FROM early_departure_requests
              WHERE employee_id IN (
                CAST(? AS TEXT),
                COALESCE((SELECT employee_code FROM users WHERE user_id = ?), '')
              ) AND lower(status) = 'pending')
           ) AS total''',
        [Session.userId, Session.userId, Session.userId],
      ),
      _db.query(
        '''SELECT basic, bonus, deductions, overtime, pay_status
           FROM monthly_salaries WHERE user_id = ? AND period = ?
           ORDER BY salary_id DESC LIMIT 1''',
        [Session.userId, period],
      ),
      _db.query(
        '''SELECT COALESCE(SUM(amount), 0) AS total FROM bonuses
           WHERE user_id = ? AND created_at >= ? AND created_at < ?''',
        [Session.userId, from, to],
      ),
      _db.query(
        '''SELECT COALESCE(SUM(amount), 0) AS total FROM deductions
           WHERE user_id = ? AND created_at >= ? AND created_at < ?''',
        [Session.userId, from, to],
      ),
      _db.query(
        '''SELECT overall_score FROM performance_evaluations
           WHERE user_id = ? AND overall_score IS NOT NULL
           ORDER BY COALESCE(evaluated_at, created_at) DESC, evaluation_id DESC LIMIT 1''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT holiday_date, name FROM holidays
           WHERE holiday_date >= ? ORDER BY holiday_date LIMIT 3''',
        [isoDate(now)],
      ),
      _db.query(
        '''SELECT activity_type, activity_message, activity_date FROM (
             SELECT 'Attendance' AS activity_type,
                    'Attendance: ' || status ||
                      CASE WHEN late_minutes > 0 THEN ' (' || late_minutes || ' min late)' ELSE '' END AS activity_message,
                    work_date || COALESCE(' ' || check_in, '') AS activity_date
             FROM attendance WHERE user_id = ?
             UNION ALL
             SELECT 'Bonus', 'Bonus added: ' || printf('%.2f', amount) ||
                    CASE WHEN COALESCE(reason, '') = '' THEN '' ELSE ' - ' || reason END,
                    created_at
             FROM bonuses WHERE user_id = ?
             UNION ALL
             SELECT 'Deduction', 'Deduction: ' || printf('%.2f', amount) ||
                    CASE WHEN COALESCE(reason, '') = '' THEN '' ELSE ' - ' || reason END,
                    created_at
             FROM deductions WHERE user_id = ?
             UNION ALL
             SELECT 'Performance', 'Performance evaluation: ' || period_label,
                    COALESCE(evaluated_at, created_at)
             FROM performance_evaluations WHERE user_id = ?
             UNION ALL
             SELECT 'Leave', leave_type || ' leave (' || status || ')', requested_at
             FROM leave_requests WHERE user_id = ?
             UNION ALL
             SELECT 'Early Departure', 'Early-departure request: ' || request_date || ' (' || status || ')', created_at
             FROM early_departure_requests
             WHERE employee_id IN (
               CAST(? AS TEXT),
               COALESCE((SELECT employee_code FROM users WHERE user_id = ?), '')
             )
             UNION ALL
             SELECT 'Manager Feedback', 'New manager feedback was recorded.', created_at
             FROM manager_feedback WHERE user_id = ?
             UNION ALL
             SELECT 'Improvement Plan', 'Improvement plan: ' || title || ' (' || status || ')', created_at
             FROM improvement_plans WHERE user_id = ?
           ) ORDER BY activity_date DESC LIMIT 8''',
        [Session.userId, Session.userId, Session.userId, Session.userId, Session.userId, Session.userId, Session.userId, Session.userId, Session.userId],
      ),
    ]);

    final attendanceRows = results[0] as List<Map<String, dynamic>>;
    final leaveRows = results[1] as List<Map<String, dynamic>>;
    final pendingRows = results[2] as List<Map<String, dynamic>>;
    final attendance = attendanceRows.isEmpty ? <String, dynamic>{} : attendanceRows.first;
    final leave = leaveRows.isEmpty ? <String, dynamic>{} : leaveRows.first;
    final pending = pendingRows.isEmpty ? <String, dynamic>{} : pendingRows.first;
    final salaryRows = results[3] as List<Map<String, dynamic>>;
    final salary = salaryRows.isEmpty ? null : salaryRows.first;
    final bonusRows = results[4] as List<Map<String, dynamic>>;
    final deductionRows = results[5] as List<Map<String, dynamic>>;
    final ratingRows = results[6] as List<Map<String, dynamic>>;
    final holidayRows = results[7] as List<Map<String, dynamic>>;
    final activityRows = results[8] as List<Map<String, dynamic>>;
    final notifications = await _notifications.getRecentNotifications(3);

    final basic = (salary?['basic'] as num?)?.toDouble() ?? 0;
    final bonus = (salary?['bonus'] as num?)?.toDouble() ?? 0;
    final deductions = (salary?['deductions'] as num?)?.toDouble() ?? 0;
    final overtime = (salary?['overtime'] as num?)?.toDouble() ?? 0;
    final detailBonus = bonusRows.isEmpty ? 0.0 : (bonusRows.first['total'] as num?)?.toDouble() ?? 0.0;
    final detailDeduction = deductionRows.isEmpty ? 0.0 : (deductionRows.first['total'] as num?)?.toDouble() ?? 0.0;

    return EmployeeDashboardData(
      presentDays: (attendance['present_days'] as num?)?.toInt() ?? 0,
      lateDays: (attendance['late_days'] as num?)?.toInt() ?? 0,
      absentDays: (attendance['absent_days'] as num?)?.toInt() ?? 0,
      leaveTotal: (leave['total_days'] as num?)?.toDouble() ?? 0,
      leaveUsed: (leave['used_days'] as num?)?.toDouble() ?? 0,
      hasLeaveBalance: ((leave['balance_rows'] as num?)?.toInt() ?? 0) > 0,
      pendingLeaveRequests: (pending['total'] as num?)?.toInt() ?? 0,
      currentMonthNetSalary: salary == null ? null : basic + bonus + overtime - deductions,
      salaryStatus: salary == null ? null : '${salary['pay_status'] ?? ''}',
      monthBonuses: detailBonus > 0 ? detailBonus : bonus,
      monthDeductions: detailDeduction > 0 ? detailDeduction : deductions,
      performanceScore: ratingRows.isEmpty ? null : (ratingRows.first['overall_score'] as num?)?.toDouble(),
      upcomingHolidays: [
        for (final row in holidayRows)
          (DateTime.tryParse('${row['holiday_date']}') ?? now, '${row['name'] ?? ''}'),
      ],
      recentNotifications: notifications,
      recentActivities: [
        for (final row in activityRows)
          DashboardActivity(
            '${row['activity_type'] ?? 'Activity'}',
            '${row['activity_message'] ?? ''}',
            DateTime.tryParse('${row['activity_date'] ?? ''}') ?? now,
          ),
      ],
    );
  }
}
