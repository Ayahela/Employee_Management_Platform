import '../../core/utils/date_time_utils.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/document_record.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/services/document_domain_service.dart';

class HrmsMappers {
  const HrmsMappers._();

  static Employee employeeFromRow(
    Map<String, dynamic> r,
    Map<String, String> departmentNamesById,
  ) =>
      Employee(
        id: r['code'] as String,
        name: r['name'] as String,
        department: departmentNamesById[r['department_id']] ?? '',
        position: r['position'] as String,
        hired: DateTime.parse(r['hired'] as String),
        basic: (r['basic'] as num).toDouble(),
        bonus: (r['bonus'] as num).toDouble(),
        deductions: (r['deductions'] as num).toDouble(),
        overtime: (r['overtime'] as num).toDouble(),
        status: r['status'] as String,
        payStatus: r['pay_status'] as String,
        role: (r['role'] as String?) ?? 'employee',
        dbId: r['id'] as String,
        phone: (r['phone'] as String?) ?? '',
        email: r['email'] as String?,
        departmentId: r['department_id'] as String?,
        photoPath: r['photo_url'] as String?,
      );

  static Map<String, dynamic> employeeToRow(Employee e, String? departmentId) => {
        'code': e.id,
        'name': e.name,
        'email': e.email,
        'phone': e.phone,
        'department_id': departmentId,
        'position': e.position,
        'hired': isoDate(e.hired),
        'basic': e.basic,
        'bonus': e.bonus,
        'deductions': e.deductions,
        'overtime': e.overtime,
        'status': e.status,
        'pay_status': e.payStatus,
        'photo_url': e.photoPath,
      };

  static Department departmentFromRow(
    Map<String, dynamic> r,
    Map<String, Employee> employeesById,
  ) =>
      Department(
        r['name'] as String,
        employeesById[r['manager_id']]?.name ?? '',
        0,
        (r['description'] as String?) ?? '',
        [],
        dbId: r['id'] as String,
        managerId: r['manager_id'] as String?,
      );

  static DocumentRecord documentFromRow(
    Map<String, dynamic> r,
    Map<String, Employee> employeesById,
    DateTime now,
    DocumentDomainService docService,
  ) {
    final expires = r['expires'] == null ? null : DateTime.parse(r['expires'] as String);
    return DocumentRecord(
      employeesById[r['employee_id']]?.name ?? 'Unknown',
      r['type'] as String,
      DateTime.parse(r['uploaded_at'] as String).toLocal(),
      expires,
      docService.computeStatus(expires, now),
      dbId: r['id'] as String,
      employeeId: r['employee_id'] as String?,
      path: r['file_path'] as String?,
    );
  }

  static AttendanceRecord attendanceFromRow(Map<String, dynamic> r, String name) {
    DateTime? ts(String key) =>
        r[key] == null ? null : DateTime.parse(r[key] as String).toLocal();
    final record = AttendanceRecord(
      name,
      '-',
      '-',
      '-',
      '-',
      r['status'] as String,
      dbId: r['id'] as String,
      employeeId: r['employee_id'] as String,
      date: DateTime.parse(r['work_date'] as String),
      checkInAt: ts('check_in'),
      checkOutAt: ts('check_out'),
      lateMinutes: (r['late_minutes'] as num?)?.toInt() ?? 0,
      inDistanceM: (r['in_distance_m'] as num?)?.toInt(),
      inVerified: (r['in_verified'] as bool?) ?? false,
      adjusted: (r['adjusted'] as bool?) ?? false,
      source: (r['source'] as String?) ?? 'Web check-in',
    );
    return record..recalc();
  }

  static AttendanceSettings attendanceSettingsFromRow(Map<String, dynamic> r) {
    final parts = (r['work_start'] as String).split(':');
    final rawWeekends = r['weekend_days'] as List<dynamic>?;
    final weekendDays = rawWeekends == null
        ? const {DateTime.friday, DateTime.saturday}
        : {for (final d in rawWeekends) (d as num).toInt()};
    return AttendanceSettings(
      startMinutes: int.parse(parts[0]) * 60 + int.parse(parts[1]),
      graceMinutes: (r['grace_minutes'] as num).toInt(),
      workHours: (r['work_hours'] as num).toDouble(),
      officeName: r['office_name'] as String,
      officeLat: (r['office_lat'] as num?)?.toDouble(),
      officeLng: (r['office_lng'] as num?)?.toDouble(),
      radiusM: (r['radius_m'] as num).toInt(),
      gpsRequired: r['gps_required'] as bool,
      weekendDays: weekendDays,
      trackingStart: r['tracking_start'] == null
          ? null
          : DateTime.parse(r['tracking_start'] as String),
    );
  }

  static Map<String, dynamic> attendanceSettingsToRow(AttendanceSettings s) => {
        'id': 1,
        'work_start': formatMinutes(s.startMinutes),
        'grace_minutes': s.graceMinutes,
        'work_hours': s.workHours,
        'office_name': s.officeName,
        'office_lat': s.officeLat,
        'office_lng': s.officeLng,
        'radius_m': s.radiusM,
        'gps_required': s.gpsRequired,
        'tracking_start': s.trackingStart == null ? null : isoDate(s.trackingStart!),
        'weekend_days': s.weekendDays.toList()..sort(),
      };

  static LeaveRequest leaveFromRow(
    Map<String, dynamic> r,
    Map<String, Employee> employeesById,
  ) {
    final id = r['employee_id'] as String;
    final e = employeesById[id];
    return LeaveRequest(
      e?.name ?? 'Unknown',
      e?.department ?? '',
      r['type'] as String,
      DateTime.parse(r['from_date'] as String),
      DateTime.parse(r['to_date'] as String),
      DateTime.parse(r['requested_on'] as String),
      (r['reason'] as String?) ?? '',
      r['status'] as String,
      r['id'] as String,
      id,
      (r['days'] as num).toInt(),
    );
  }

  static Holiday holidayFromRow(Map<String, dynamic> r) => Holiday(
        DateTime.parse(r['holiday_date'] as String),
        r['name'] as String,
        dbId: r['id'] as String,
      );
}
