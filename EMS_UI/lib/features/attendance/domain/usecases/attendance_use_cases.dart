import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/features/attendance/domain/repositories/attendance_repository.dart';

class AttendanceUseCases {
  const AttendanceUseCases(this._repository);
  final AttendanceRepository _repository;

  Future<AttendanceDay?> day(DateTime date) => _repository.day(date);
  Future<AttendanceDay?> today() => _repository.today();
  Future<List<AttendanceDay>> recent(int limit) => _repository.recent(limit);
  Future<List<AttendanceDay>> month(int year, int month) => _repository.month(year, month);
  Future<AttendanceSettings> settings() => _repository.settings();
  Future<String> punch() => _repository.punch();
  Future<List<DateTime>> absences() => _repository.absences();
  Future<Map<int, String>> holidaysInMonth(int year, int month) =>
      _repository.holidaysInMonth(year, month);
  Future<List<(DateTime, String)>> holidays() => _repository.holidays();
  Future<MonthSummary> summary() => _repository.summary();
}
