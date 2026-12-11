import 'package:ems/features/payroll/domain/entities/payroll_models.dart';
import 'package:ems/features/payroll/domain/repositories/payroll_repository.dart';

class PayrollUseCases {
  const PayrollUseCases(this._repository);
  final PayrollRepository _repository;

  Future<PayrollRecord> getMonthlyPayrollDetails([String? period]) => _repository.getMonthlyPayrollDetails(period);
  Future<List<PayrollRecord>> getSalaryHistory() => _repository.getSalaryHistory();
  Future<List<BonusDeductionItem>> getBonusDeductionReasons() => _repository.getBonusDeductionReasons();
  Future<Salary> salary() => _repository.salary();
  Future<List<DeductionItem>> deductions() => _repository.deductions();
}
