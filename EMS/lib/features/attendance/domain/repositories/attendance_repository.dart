import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';

abstract class AttendanceRepository {
  Future<AttendanceDay?> day(DateTime date);
  Future<AttendanceDay?> today();
  Future<List<AttendanceDay>> recent(int limit);
  Future<List<AttendanceDay>> month(int year, int month);
  Future<AttendanceSettings> settings();
  Future<String> punch();
  Future<List<DateTime>> absences();
  Future<Map<int, String>> holidaysInMonth(int year, int month);
  Future<List<(DateTime, String)>> holidays();
  Future<MonthSummary> summary();
}
