import '../entities/department.dart';
import '../entities/employee.dart';

class DepartmentDomainService {
  const DepartmentDomainService();

  void recount(List<Department> departments, List<Employee> employees) {
    for (final d in departments) {
      final members = employees.where((e) => e.department == d.name).toList();
      d.count = members.length;
      d.team = [
        for (final e in members.where((e) => e.name != d.manager).take(3)) e.name,
      ];
    }
  }

  /// Returns a blocker reason if [department] cannot be deleted, or null if it can.
  String? deleteBlocker(
    Department department,
    List<Employee> employees, {
    required bool backendEnabled,
  }) {
    final inUse = backendEnabled
        ? employees.any((e) => e.department == department.name)
        : department.count > 0;
    return inUse ? 'Reassign its employees first.' : null;
  }
}
