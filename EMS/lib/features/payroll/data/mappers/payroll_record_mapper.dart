import 'package:ems/features/payroll/domain/entities/payroll_models.dart';

/// Maps Turso monthly_salaries query rows into a payroll domain entity.
class PayrollRecordMapper {
  static PayrollRecord fromRow(Map<String, dynamic> row) => PayrollRecord(
        id: (row['salary_id'] as num?)?.toInt() ?? 0,
        userId: (row['user_id'] as num?)?.toInt() ?? 0,
        period: '${row['period'] ?? ''}',
        basic: (row['basic'] as num?)?.toDouble() ?? 0,
        bonus: (row['bonus'] as num?)?.toDouble() ?? 0,
        bonusReason: '${row['bonus_reason'] ?? ''}',
        deductions: (row['deductions'] as num?)?.toDouble() ?? 0,
        deductionReason: '${row['deduction_reason'] ?? ''}',
        overtime: (row['overtime'] as num?)?.toDouble() ?? 0,
        overtimeHours: (row['overtime_hours'] as num?)?.toDouble() ?? 0,
        payStatus: '${row['pay_status'] ?? 'Pending'}',
        payoutDate: '${row['payout_date'] ?? ''}',
      );
}
