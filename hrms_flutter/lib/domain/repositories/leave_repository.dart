import '../entities/employee.dart';
import '../entities/leave_request.dart';

abstract interface class LeaveRepository {
  Future<List<Holiday>> getHolidays();
  Future<String> insertHoliday(DateTime date, String name);
  Future<void> deleteHoliday(String dbId);

  Future<List<LeaveRequest>> getLeaveRequests(Map<String, Employee> employeesById);
  Future<String> insertLeaveRequest({
    required String employeeDbId,
    required String type,
    required DateTime from,
    required DateTime to,
    required int days,
    required String reason,
    required DateTime requestedOn,
  });
  Future<void> updateLeaveStatus(String dbId, String status);
  Future<void> deleteLeaveRequest(String dbId);
  Future<void> updateLeaveDays(String dbId, int days);

  Future<Map<String, List<int>>> getLeaveBalances(
    int year,
    Map<String, Employee> employeesById,
  );
  Future<void> saveLeaveBalance({
    required String employeeDbId,
    required int year,
    required List<int> days,
    required String reason,
  });
}
