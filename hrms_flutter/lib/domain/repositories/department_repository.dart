import '../entities/department.dart';
import '../entities/employee.dart';

abstract interface class DepartmentRepository {
  Future<List<Department>> getDepartments(Map<String, Employee> employeesById);
  Future<String> createDepartment({
    required String name,
    required String description,
    String? managerId,
  });
  Future<void> updateDepartment(
    String dbId, {
    required String name,
    required String description,
    String? managerId,
  });
  Future<void> clearManager(String dbId);
  Future<void> setManager(String dbId, String managerId);
  Future<void> deleteDepartment(String dbId);
}
