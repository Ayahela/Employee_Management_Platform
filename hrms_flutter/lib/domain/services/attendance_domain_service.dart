import '../../core/utils/date_time_utils.dart';
import '../entities/attendance.dart';
import '../entities/employee.dart';
import '../entities/leave_request.dart';
import 'leave_domain_service.dart';

class AttendanceDomainService {
  const AttendanceDomainService();

  bool isWorkingDay(
    DateTime day,
    Set<String> holidayKeys, {
    Set<int> weekendDays = const {DateTime.friday, DateTime.saturday},
  }) =>
      !weekendDays.contains(day.weekday) &&
      !holidayKeys.contains(isoDate(day));

  bool absenceCounts({
    required DateTime day,
    required DateTime today,
    required DateTime now,
    required AttendanceSettings settings,
  }) {
    if (day.isBefore(dateOnly(settings.trackingStart ?? today))) return false;
    if (day.isBefore(dateOnly(today))) return true;
    if (!sameDay(day, today)) return false;
    return now.hour * 60 + now.minute > settings.startMinutes + settings.graceMinutes;
  }

  List<AttendanceRecord> attendanceOn({
    required DateTime day,
    required DateTime today,
    required DateTime now,
    required bool backendEnabled,
    required List<AttendanceRecord> records,
    required List<Employee> employees,
    required List<LeaveRequest> leaves,
    required Set<String> holidayKeys,
    required AttendanceSettings settings,
    required LeaveDomainService leaveService,
  }) {
    final targetDay = dateOnly(day);
    final rows = [
      for (final r in records)
        if (r.date == null || sameDay(r.date!, targetDay)) r,
    ];
    if (!backendEnabled ||
        targetDay.isAfter(dateOnly(today)) ||
        !isWorkingDay(targetDay, holidayKeys, weekendDays: settings.weekendDays)) {
      return rows;
    }

    final existingIds = {for (final r in rows) r.employeeId};
    for (final e in employees) {
      if (e.status != 'Active' ||
          existingIds.contains(e.storageKey) ||
          dateOnly(e.hired).isAfter(targetDay)) {
        continue;
      }
      if (leaveService.approvedLeaveOn(e, targetDay, leaves)) {
        rows.add(
          AttendanceRecord(
            e.name, '-', '-', '-', '-', 'On leave',
            employeeId: e.storageKey,
            date: targetDay,
            source: 'Approved leave',
          ),
        );
      } else if (absenceCounts(
        day: targetDay,
        today: today,
        now: now,
        settings: settings,
      )) {
        rows.add(
          AttendanceRecord(
            e.name, '-', '-', '-', '-', 'Absent',
            employeeId: e.storageKey,
            date: targetDay,
            source: 'Not recorded',
          ),
        );
      }
    }
    return rows;
  }

  List<AttendanceSummary> monthlySummary({
    required DateTime month,
    required DateTime today,
    required DateTime now,
    required List<Employee> employees,
    required List<AttendanceRecord> records,
    required List<LeaveRequest> leaves,
    required Set<String> holidayKeys,
    required AttendanceSettings settings,
    required LeaveDomainService leaveService,
  }) {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);
    final out = <AttendanceSummary>[];

    for (final e in employees) {
      if (e.status != 'Active' || dateOnly(e.hired).isAfter(last)) continue;
      final key = e.storageKey;
      final recs = {
        for (final r in records)
          if (r.employeeId == key &&
              r.date != null &&
              r.date!.year == month.year &&
              r.date!.month == month.month)
            r.date!.day: r,
      };
      var working = 0, present = 0, lateDays = 0, absent = 0, leave = 0;
      var worked = Duration.zero;
      for (var d = first; !d.isAfter(last); d = DateTime(d.year, d.month, d.day + 1)) {
        final r = recs[d.day];
        if (r != null) {
          worked += r.worked ?? Duration.zero;
          if (isWorkingDay(d, holidayKeys, weekendDays: settings.weekendDays)) {
            working++;
            present++;
            if (r.status == 'Late') lateDays++;
          }
        } else if (!isWorkingDay(d, holidayKeys, weekendDays: settings.weekendDays) || d.isBefore(dateOnly(e.hired))) {
          continue;
        } else if (leaveService.approvedLeaveOn(e, d, leaves)) {
          leave++;
        } else if (absenceCounts(day: d, today: today, now: now, settings: settings)) {
          working++;
          absent++;
        }
      }
      out.add(
        AttendanceSummary(
          e.name,
          e.id,
          e.department,
          working,
          present,
          lateDays,
          absent,
          leave,
          worked,
        ),
      );
    }
    return out;
  }
}
