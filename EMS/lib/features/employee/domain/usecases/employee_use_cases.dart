import 'package:ems/features/employee/domain/repositories/employee_repository.dart';

/// Employee/profile-oriented actions that do not belong to attendance,
/// leave, payroll, or another dedicated feature.
class EmployeeUseCases {
  const EmployeeUseCases(this._repository);
  final EmployeeRepository _repository;

  Future<Map<String, String>> settings() => _repository.settings();
  Future<String> currency() => _repository.currency();
  Future<void> updatePersonalInfo(String fullName, String phone) =>
      _repository.updatePersonalInfo(fullName, phone);
  Future<List<Map<String, dynamic>>> organizationStructure() =>
      _repository.organizationStructure();
}
