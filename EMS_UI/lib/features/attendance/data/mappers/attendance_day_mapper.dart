import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';

/// Converts Turso attendance rows into domain entities.
class AttendanceDayMapper {
  static AttendanceDay fromRow(Map<String, dynamic> row) => AttendanceDay(
        id: (row['attendance_id'] as num?)?.toInt() ?? 0,
        date: '${row['work_date'] ?? ''}',
        status: _normaliseStatus('${row['status'] ?? ''}'),
        lateMinutes: (row['late_minutes'] as num?)?.toInt() ?? 0,
        checkIn: _clean(row['check_in']),
        checkOut: _clean(row['check_out']),
      );

  static String _normaliseStatus(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    switch (trimmed.toLowerCase()) {
      case 'present': return 'Present';
      case 'late': return 'Late';
      case 'absent': return 'Absent';
      case 'on leave': return 'On leave';
      case 'holiday': return 'Holiday';
      case 'weekend': return 'Weekend';
      default: return trimmed;
    }
  }

  static String? _clean(Object? value) {
    final text = '${value ?? ''}';
    return text.isEmpty ? null : text;
  }
}
