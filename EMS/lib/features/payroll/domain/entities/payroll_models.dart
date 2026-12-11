class PayrollRecord {
  final int id;
  final int userId;
  final String period;
  final double basic;
  final double bonus;
  final String bonusReason;
  final double deductions;
  final String deductionReason;
  final double overtime;
  final double overtimeHours;
  final String payStatus;
  final String payoutDate;

  const PayrollRecord({
    required this.id,
    required this.userId,
    required this.period,
    required this.basic,
    required this.bonus,
    required this.bonusReason,
    required this.deductions,
    required this.deductionReason,
    required this.overtime,
    required this.overtimeHours,
    required this.payStatus,
    required this.payoutDate,
  });

  double get net => basic + bonus + overtime - deductions;
}

class Salary {
  const Salary({
    required this.basic,
    required this.bonus,
    required this.deductions,
    required this.overtime,
    required this.payStatus,
  });

  final double basic;
  final double bonus;
  final double deductions;
  final double overtime;
  final String payStatus;
  double get net => basic + bonus + overtime - deductions;
}

class DeductionItem {
  const DeductionItem(this.period, this.amount, this.status);
  final String period;
  final double amount;
  final String status;
}

class BonusDeductionItem {
  final int id;
  final String period;
  final String type;
  final double amount;
  final String reason;
  final String status;
  final String date;

  const BonusDeductionItem({
    required this.id,
    required this.period,
    required this.type,
    required this.amount,
    required this.reason,
    required this.status,
    required this.date,
  });
}
