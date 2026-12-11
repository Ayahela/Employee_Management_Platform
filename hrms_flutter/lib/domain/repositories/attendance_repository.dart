import '../entities/attendance.dart';

abstract interface class AttendanceRepository {
  Future<AttendanceSettings?> getSettings();
  Future<void> saveSettings(AttendanceSettings settings);
  Future<List<AttendanceRecord>> getRecords(
    String fromIsoDate,
    String toIsoDate, {
    required String Function(String? employeeId) resolveEmployeeName,
  });
  Future<String> insertRecord(Map<String, dynamic> payload);
  Future<void> updateRecord(String dbId, Map<String, dynamic> payload);
}
