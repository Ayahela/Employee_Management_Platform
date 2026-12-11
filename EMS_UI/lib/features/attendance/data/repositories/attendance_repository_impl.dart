import 'package:ems/core/network/ems_db.dart';
import 'package:flutter/foundation.dart';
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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonthStart = DateTime(now.year, now.month, 1);
    final rangeStart = DateTime(now.year, now.month - 11, 1);
    final from = isoDate(rangeStart);
    final through = isoDate(today);

    // Keep explicitly recorded Absent rows (case-insensitive) across the employee's history.
    final explicitRows = await _db.query(
      '''SELECT work_date FROM attendance
         WHERE user_id = ? AND lower(trim(COALESCE(status, ''))) = 'absent'
           AND work_date <= ?
         ORDER BY work_date DESC LIMIT 60''',
      [Session.userId, through],
    );
    final absentKeys = <String>{
      for (final row in explicitRows)
        if (DateTime.tryParse('${row['work_date'] ?? ''}') != null)
          isoDate(DateTime.parse('${row['work_date']}')),
    };

    // The calendar already treats a missed past working day as absent. Build the same
    // list here so the dedicated Absence screen does not depend on HR inserting an
    // explicit `Absent` attendance row for every missed day.
    final attendanceRows = await _db.query(
      '''SELECT work_date FROM attendance
         WHERE user_id = ? AND work_date >= ? AND work_date <= ?''',
      [Session.userId, from, through],
    );
    final attendedKeys = <String>{};
    final monthsWithRecords = <String>{};
    for (final row in attendanceRows) {
      final parsed = DateTime.tryParse('${row['work_date'] ?? ''}');
      if (parsed == null) continue;
      final key = isoDate(parsed);
      attendedKeys.add(key);
      monthsWithRecords.add('${parsed.year}-${parsed.month.toString().padLeft(2, '0')}');
    }

    final cfg = await settings();
    final holidayRows = await _db.query(
      '''SELECT holiday_date FROM holidays
         WHERE holiday_date >= ? AND holiday_date <= ?''',
      [from, through],
    );
    final holidayKeys = <String>{
      for (final row in holidayRows)
        if (DateTime.tryParse('${row['holiday_date'] ?? ''}') != null)
          isoDate(DateTime.parse('${row['holiday_date']}')),
    };

    DateTime? hireDate;
    final userRows = await _db.query(
      'SELECT hire_date FROM users WHERE user_id = ?',
      [Session.userId],
    );
    if (userRows.isNotEmpty) {
      final rawHireDate = userRows.first['hire_date'];
      final parsed = DateTime.tryParse('${rawHireDate ?? ''}');
      if (parsed != null) hireDate = DateTime(parsed.year, parsed.month, parsed.day);
    }

    // Exclude approved annual leave dates when the full leave columns are installed.
    final approvedLeaveKeys = <String>{};
    try {
      final leaveColumns = await _db.query('PRAGMA table_info(leave_requests)');
      final names = {for (final column in leaveColumns) '${column['name']}'};
      if (names.contains('from_date') && names.contains('to_date')) {
        final approvedRows = await _db.query(
          '''SELECT from_date, to_date FROM leave_requests
             WHERE user_id = ? AND lower(status) = 'approved'
               AND to_date >= ? AND from_date <= ?''',
          [Session.userId, from, through],
        );
        for (final row in approvedRows) {
          final start = DateTime.tryParse('${row['from_date'] ?? ''}');
          final end = DateTime.tryParse('${row['to_date'] ?? row['from_date'] ?? ''}');
          if (start == null || end == null) continue;
          for (var day = DateTime(start.year, start.month, start.day);
              !day.isAfter(DateTime(end.year, end.month, end.day));
              day = day.add(const Duration(days: 1))) {
            approvedLeaveKeys.add(isoDate(day));
          }
        }
      }
    } catch (e) {
      // Older databases may not have the full leave-request date columns yet.
      debugPrint('ABSENCE LEAVE EXCLUSION: $e');
    }

    final todayIsPastGrace = (now.hour * 60 + now.minute) >
        (cfg.startMinutes + cfg.graceMinutes);
    var monthCursor = rangeStart;
    while (!monthCursor.isAfter(currentMonthStart)) {
      final monthKey = '${monthCursor.year}-${monthCursor.month.toString().padLeft(2, '0')}';
      final isCurrentMonth = monthCursor.year == now.year && monthCursor.month == now.month;
      // Match AttendanceHistory: derive missing days for the current month, and for a
      // historical month only when that month has at least one attendance record.
      if (isCurrentMonth || monthsWithRecords.contains(monthKey)) {
        final lastDay = isCurrentMonth ? today.day : DateTime(monthCursor.year, monthCursor.month + 1, 0).day;
        for (var dayNumber = 1; dayNumber <= lastDay; dayNumber++) {
          final day = DateTime(monthCursor.year, monthCursor.month, dayNumber);
          if (hireDate != null && day.isBefore(hireDate!)) continue;
          if (cfg.weekendDays.contains(day.weekday)) continue;
          final key = isoDate(day);
          if (holidayKeys.contains(key) || approvedLeaveKeys.contains(key) || attendedKeys.contains(key)) continue;
          final isPastDay = day.isBefore(today);
          final isAbsentToday = day == today && todayIsPastGrace;
          if (isPastDay || isAbsentToday) absentKeys.add(key);
        }
      }
      monthCursor = DateTime(monthCursor.year, monthCursor.month + 1, 1);
    }

    final parsedDates = absentKeys
        .map((key) => DateTime.tryParse(key))
        .whereType<DateTime>()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return parsedDates.take(60).toList();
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
                SUM(CASE WHEN lower(trim(COALESCE(status, ''))) = 'absent' THEN 1 ELSE 0 END) AS absent,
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
    final absenceDates = await absences();
    final absentThisMonth = absenceDates
        .where((date) => date.year == now.year && date.month == now.month)
        .length;
    return MonthSummary(
      (attendance['present'] as num?)?.toInt() ?? 0,
      absentThisMonth,
      holidayCount,
      late: (attendance['late'] as num?)?.toInt() ?? 0,
    );
  }

  DateTime _date(Object? value) => DateTime.tryParse('${value ?? ''}') ?? DateTime.now();
}
