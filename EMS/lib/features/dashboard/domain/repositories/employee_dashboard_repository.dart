import 'package:ems/features/dashboard/domain/entities/employee_dashboard_data.dart';

abstract class EmployeeDashboardRepository {
  Future<EmployeeDashboardData> load();
}
