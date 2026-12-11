import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/services/location_service.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/utils/geo_utils.dart';
import 'package:ems/features/attendance/data/mappers/attendance_day_mapper.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/features/attendance/domain/repositories/attendance_repository.dart';

class AttendanceRepositoryImpl implements AttendanceRepository {
  AttendanceRepositoryImpl(this._db);
  final EmsDb _db;

  static const _columns =
      'attendance_id, work_date, check_in, check_out, status, late_minutes';

  @override
  Future<AttendanceDay?> day(DateTime date) async {
    final rows = await _db.query(
      'SELECT $_columns FROM attendance WHERE user_id = ? AND work_date = ?',
      [Session.userId, isoDate(date)],
    );
    return rows.isEmpty ? null : AttendanceDayMapper.fromRow(rows.first);
  }

  @override
  Future<AttendanceDay?> today() => day(DateTime.now());

  @override
  Future<List<AttendanceDay>> recent(int limit) async {
    final rows = await _db.query(
      'SELECT $_columns FROM attendance WHERE user_id = ? ORDER BY work_date DESC LIMIT ?',
      [Session.userId, limit],
    );
    return [for (final row in rows) AttendanceDayMapper.fromRow(row)];
  }

  @override
  Future<List<AttendanceDay>> month(int year, int month) async {
    final rows = await _db.query(
      '''SELECT $_columns FROM attendance
         WHERE user_id = ? AND work_date >= ? AND work_date < ?
         ORDER BY work_date''',
      [
        Session.userId,
        isoDate(DateTime(year, month, 1)),
        isoDate(DateTime(year, month + 1, 1)),
      ],
    );
    return [for (final row in rows) AttendanceDayMapper.fromRow(row)];
  }

  @override
  Future<AttendanceSettings> settings() async {
    final rows = await _db.query(
      "SELECT key, value FROM settings WHERE key LIKE 'attendance.%' OR key IN ('work_start', 'late_grace')",
    );
    final m = {for (final r in rows) '${r['key']}': '${r['value'] ?? ''}'};
    int intVal(String k, int fallback) => int.tryParse(m['attendance.$k'] ?? '') ?? fallback;

    final startMinutes = m.containsKey('attendance.start_minutes')
        ? intVal('start_minutes', 9 * 60)
        : (minutesOf(m['work_start']) ?? 9 * 60);
    final graceMinutes = m.containsKey('attendance.grace_minutes')
        ? intVal('grace_minutes', 15)
        : (int.tryParse(m['late_grace'] ?? '') ?? 15);

    final weekendRaw = m['attendance.weekend_days'] ?? '5,6';
    final weekendDays = weekendRaw
        .split(',')
        .map((e) => int.tryParse(e.trim()))
        .whereType<int>()
        .toSet();

    return AttendanceSettings(
      startMinutes: startMinutes,
      graceMinutes: graceMinutes,
      workHours: double.tryParse(m['attendance.work_hours'] ?? '') ?? 8,
      officeName: (m['attendance.office_name'] ?? '').trim().isEmpty
          ? 'Head office'
          : m['attendance.office_name']!.trim(),
      officeLat: double.tryParse(m['attendance.office_lat'] ?? ''),
      officeLng: double.tryParse(m['attendance.office_lng'] ?? ''),
      radiusM: intVal('radius_m', 200),
      gpsRequired: m['attendance.gps_required'] != '0',
      weekendDays: weekendDays.isEmpty ? const {DateTime.friday, DateTime.saturday} : weekendDays,
    );
  }

  /// First press checks in; the next press checks out. Verifies GPS when required by HR.
  @override
  Future<String> punch() async {
    final now = DateTime.now();
    final time = hhmm(now);
    final current = await day(now);
    if (current != null && current.checkIn == null && current.status == 'On leave') {
      return 'You are on leave today.';
    }
    if (current != null && current.checkOut != null) {
      return 'You already checked out today.';
    }

    final cfg = await settings();
    if (cfg.gpsRequired && !cfg.hasOffice) {
      return 'Office location is not set by HR yet. Please try again later.';
    }

    GeoFix? fix;
    int? distance;
    var verified = false;
    try {
      fix = await currentLocation();
    } catch (e) {
      if (cfg.gpsRequired) return '$e';
    }

    if (fix != null && cfg.hasOffice) {
      distance = distanceMeters(fix.lat, fix.lng, cfg.officeLat!, cfg.officeLng!).round();
      verified = distance <= cfg.radiusM;
    }

    if (cfg.gpsRequired && !verified) {
      return distance == null
          ? 'Could not verify your distance from ${cfg.officeName}.'
          : 'You are $distance m away from ${cfg.officeName}. Allowed radius is ${cfg.radiusM} m.';
    }

    if (current != null && current.checkIn != null) {
      await _db.query(
        'UPDATE attendance SET check_out = ? WHERE attendance_id = ?',
        [time, current.id],
      );
      return distance != null
          ? 'Checked out at ${to12h(time)} ($distance m from ${cfg.officeName}).'
          : 'Checked out at ${to12h(time)}.';
    }

    final lateMinutes = cfg.lateMinutesFor(now);
    final status = lateMinutes > 0 ? 'Late' : 'Present';

    if (current == null) {
      await _db.query(
        '''INSERT INTO attendance (attendance_id, user_id, work_date, check_in, status, late_minutes, latitude, longitude)
           SELECT COALESCE(MAX(attendance_id), 0) + 1, ?, ?, ?, ?, ?, ?, ? FROM attendance''',
        [Session.userId, isoDate(now), time, status, lateMinutes, fix?.lat, fix?.lng],
      );
    } else {
      await _db.query(
        '''UPDATE attendance
           SET check_in = ?, status = ?, late_minutes = ?, latitude = ?, longitude = ?
           WHERE attendance_id = ?''',
        [time, status, lateMinutes, fix?.lat, fix?.lng, current.id],
      );
    }

    final locNote = distance != null ? ' ($distance m from ${cfg.officeName})' : '';
    return lateMinutes > 0
        ? 'Checked in at ${to12h(time)} ($lateMinutes min late)$locNote.'
        : 'Checked in at ${to12h(time)}$locNote.';
  }

  @override
  Future<List<DateTime>> absences() async {
    final rows = await _db.query(
      "SELECT work_date FROM attendance WHERE user_id = ? AND status = 'Absent' ORDER BY work_date DESC LIMIT 60",
      [Session.userId],
    );
    return [for (final row in rows) _date(row['work_date'])];
  }

  @override
  Future<Map<int, String>> holidaysInMonth(int year, int month) async {
    final rows = await _db.query(
      'SELECT holiday_date, name FROM holidays WHERE holiday_date >= ? AND holiday_date < ?',
      [isoDate(DateTime(year, month, 1)), isoDate(DateTime(year, month + 1, 1))],
    );
    return {for (final row in rows) _date(row['holiday_date']).day: '${row['name']}'};
  }

  @override
  Future<List<(DateTime, String)>> holidays() async {
    final rows = await _db.query(
      'SELECT holiday_date, name FROM holidays WHERE holiday_date >= ? ORDER BY holiday_date',
      [isoDate(DateTime(DateTime.now().year, 1, 1))],
    );
    return [for (final row in rows) (_date(row['holiday_date']), '${row['name']}')];
  }

  @override
  Future<MonthSummary> summary() async {
    final now = DateTime.now();
    final from = isoDate(DateTime(now.year, now.month, 1));
    final to = isoDate(DateTime(now.year, now.month + 1, 1));
    final attendanceRows = await _db.query(
      '''SELECT SUM(CASE WHEN status IN ('Present', 'Late') THEN 1 ELSE 0 END) AS present,
                SUM(CASE WHEN status = 'Absent' THEN 1 ELSE 0 END) AS absent,
                SUM(CASE WHEN status = 'Late' OR late_minutes > 0 THEN 1 ELSE 0 END) AS late
         FROM attendance WHERE user_id = ? AND work_date >= ? AND work_date < ?''',
      [Session.userId, from, to],
    );
    final holidayRows = await _db.query(
      'SELECT COUNT(*) AS total FROM holidays WHERE holiday_date >= ? AND holiday_date < ?',
      [from, to],
    );
    final attendance = attendanceRows.isEmpty ? <String, dynamic>{} : attendanceRows.first;
    final holidayCount = holidayRows.isEmpty
        ? 0
        : (holidayRows.first['total'] as num?)?.toInt() ?? 0;
    return MonthSummary(
      (attendance['present'] as num?)?.toInt() ?? 0,
      (attendance['absent'] as num?)?.toInt() ?? 0,
      holidayCount,
      late: (attendance['late'] as num?)?.toInt() ?? 0,
    );
  }

  DateTime _date(Object? value) => DateTime.tryParse('${value ?? ''}') ?? DateTime.now();
}
