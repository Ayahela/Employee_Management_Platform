import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/payroll/domain/entities/payroll_models.dart';
import 'package:ems/features/payroll/data/mappers/payroll_record_mapper.dart';
import 'package:ems/features/payroll/domain/repositories/payroll_repository.dart';

class PayrollRepositoryImpl implements PayrollRepository {
  PayrollRepositoryImpl(this._db);

  final EmsDb _db;

  /// Uses the actual monthly_salaries columns in Turso.
  @override
  Future<PayrollRecord> getMonthlyPayrollDetails([String? periodStr]) async {
    final targetPeriod = periodStr ?? periodOf(DateTime.now());
    final rows = await _db.query(
      '''SELECT salary_id, user_id, period, basic, bonus, deductions, overtime, pay_status
         FROM monthly_salaries WHERE user_id = ? AND period = ?
         ORDER BY salary_id DESC LIMIT 1''',
      [Session.userId, targetPeriod],
    );
    if (rows.isNotEmpty) return PayrollRecordMapper.fromRow(rows.first);

    // If payroll has not been generated, show the stored contractual base salary
    // from users and clearly label the month as not generated.
    final userRows = await _db.query(
      'SELECT user_id, base_salary FROM users WHERE user_id = ?',
      [Session.userId],
    );
    final base = userRows.isEmpty ? 0.0 : (userRows.first['base_salary'] as num?)?.toDouble() ?? 0.0;
    return PayrollRecord(
      id: 0,
      userId: Session.userId,
      period: targetPeriod,
      basic: base,
      bonus: 0,
      bonusReason: '',
      deductions: 0,
      deductionReason: '',
      overtime: 0,
      overtimeHours: 0,
      payStatus: 'Not generated',
      payoutDate: '',
    );
  }

  @override
  Future<List<PayrollRecord>> getSalaryHistory() async {
    final rows = await _db.query(
      '''SELECT salary_id, user_id, period, basic, bonus, deductions, overtime, pay_status
         FROM monthly_salaries WHERE user_id = ?
         ORDER BY period DESC, salary_id DESC''',
      [Session.userId],
    );
    return [for (final row in rows) PayrollRecordMapper.fromRow(row)];
  }

  /// Detail reasons are read from the actual bonuses and deductions tables,
  /// not guessed from monthly totals.
  @override
  Future<List<BonusDeductionItem>> getBonusDeductionReasons() async {
    final results = await Future.wait([
      _db.query(
        '''SELECT bonus_id AS item_id, created_at, amount, reason
           FROM bonuses WHERE user_id = ? ORDER BY created_at DESC, bonus_id DESC''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT deduction_id AS item_id, created_at, amount, reason, status
           FROM deductions WHERE user_id = ? ORDER BY created_at DESC, deduction_id DESC''',
        [Session.userId],
      ),
    ]);
    final items = <BonusDeductionItem>[];
    for (final row in results[0] as List<Map<String, dynamic>>) {
      final date = '${row['created_at'] ?? ''}';
      items.add(BonusDeductionItem(
        id: (row['item_id'] as num?)?.toInt() ?? 0,
        period: date.length >= 7 ? date.substring(0, 7) : '',
        type: 'Bonus',
        amount: (row['amount'] as num?)?.toDouble() ?? 0,
        reason: '${row['reason'] ?? ''}',
        status: 'Recorded',
        date: date,
      ));
    }
    for (final row in results[1] as List<Map<String, dynamic>>) {
      final date = '${row['created_at'] ?? ''}';
      items.add(BonusDeductionItem(
        id: (row['item_id'] as num?)?.toInt() ?? 0,
        period: date.length >= 7 ? date.substring(0, 7) : '',
        type: 'Deduction',
        amount: (row['amount'] as num?)?.toDouble() ?? 0,
        reason: '${row['reason'] ?? ''}',
        status: '${row['status'] ?? 'pending'}',
        date: date,
      ));
    }
    items.sort((a, b) => b.date.compareTo(a.date));
    return items;
  }

  @override
  Future<Salary> salary() async {
    final rows = await _db.query(
      '''SELECT basic, bonus, deductions, overtime, pay_status
         FROM monthly_salaries WHERE user_id = ? AND period = ?''',
      [Session.userId, periodOf(DateTime.now())],
    );
    if (rows.isNotEmpty) {
      final row = rows.first;
      return Salary(
        basic: (row['basic'] as num?)?.toDouble() ?? 0,
        bonus: (row['bonus'] as num?)?.toDouble() ?? 0,
        deductions: (row['deductions'] as num?)?.toDouble() ?? 0,
        overtime: (row['overtime'] as num?)?.toDouble() ?? 0,
        payStatus: '${row['pay_status'] ?? 'Pending'}',
      );
    }
    final users = await _db.query(
      'SELECT base_salary FROM users WHERE user_id = ?',
      [Session.userId],
    );
    final basic = users.isEmpty
        ? 0.0
        : (users.first['base_salary'] as num?)?.toDouble() ?? 0.0;
    return Salary(
      basic: basic,
      bonus: 0,
      deductions: 0,
      overtime: 0,
      payStatus: 'Pending',
    );
  }

  @override
  Future<List<DeductionItem>> deductions() async {
    final rows = await _db.query(
      '''SELECT period, deductions, pay_status FROM monthly_salaries
         WHERE user_id = ? AND deductions > 0 ORDER BY period DESC''',
      [Session.userId],
    );
    return [
      for (final row in rows)
        DeductionItem(
          '${row['period']}',
          (row['deductions'] as num?)?.toDouble() ?? 0,
          '${row['pay_status'] ?? 'Pending'}',
        ),
    ];
  }
}
