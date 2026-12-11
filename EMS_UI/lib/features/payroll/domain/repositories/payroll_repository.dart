import 'package:ems/features/payroll/domain/entities/payroll_models.dart';

abstract class PayrollRepository {
  Future<PayrollRecord> getMonthlyPayrollDetails([String? periodStr]);
  Future<List<PayrollRecord>> getSalaryHistory();
  Future<List<BonusDeductionItem>> getBonusDeductionReasons();
  Future<Salary> salary();
  Future<List<DeductionItem>> deductions();
}
