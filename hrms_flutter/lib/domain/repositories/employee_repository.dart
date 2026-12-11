import 'dart:typed_data';

import '../entities/department.dart';
import '../entities/employee.dart';

abstract interface class EmployeeRepository {
  Future<List<Employee>> getEmployees(List<Department> departments);
  Future<String> createEmployee(Employee employee, String? departmentId, String password);
  Future<void> updateEmployee(Employee employee, String? departmentId);
  Future<void> updatePhotoPath(String dbId, String photoPath);
  Future<void> deleteEmployee(String dbId);
  Future<String> uploadPhoto(String employeeDbId, String fileName, Uint8List bytes);
  Future<String?> getSignedUrl(String path);
}
