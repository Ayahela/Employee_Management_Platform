import 'package:ems/features/dashboard/domain/entities/employee_dashboard_data.dart';
import 'package:ems/features/dashboard/domain/repositories/employee_dashboard_repository.dart';

class LoadEmployeeDashboard {
  const LoadEmployeeDashboard(this._repository);
  final EmployeeDashboardRepository _repository;
  Future<EmployeeDashboardData> call() => _repository.load();
}
