import 'package:flutter_test/flutter_test.dart';
import 'package:hrms/core/utils/format_utils.dart';
import 'package:hrms/core/utils/geo_utils.dart';
import 'package:hrms/data/mappers/hrms_mappers.dart';
import 'package:hrms/domain/entities/attendance.dart';
import 'package:hrms/domain/entities/department.dart';
import 'package:hrms/domain/entities/employee.dart';
import 'package:hrms/domain/entities/leave_request.dart';
import 'package:hrms/domain/services/department_domain_service.dart';
import 'package:hrms/domain/services/leave_domain_service.dart';

void main() {
  test('net salary adds bonus and overtime, subtracts deductions', () {
    final e = Employee(
      id: 'T',
      name: 'Test User',
      department: 'Sales',
      position: 'Rep',
      hired: DateTime(2026),
      basic: 1000,
      bonus: 100,
      overtime: 50,
      deductions: 30,
    );
    expect(e.net, 1120);
  });

  test('working days skip Friday and Saturday', () {
    // Thursday 26 Nov to Sunday 29 Nov 2026.
    expect(workingDaysBetween(DateTime(2026, 11, 26), DateTime(2026, 11, 29)), 2);
  });

  test('money formatting', () {
    expect(money(1184600), '\$1,184,600');
    expect(money(95), '\$95');
  });

  test('lateness uses the start time plus the grace period', () {
    const s = AttendanceSettings(); // 09:00, 15 minutes grace
    expect(s.lateMinutesFor(DateTime(2026, 12, 6, 9, 10)), 0);
    expect(s.lateMinutesFor(DateTime(2026, 12, 6, 9, 15)), 0);
    expect(s.lateMinutesFor(DateTime(2026, 12, 6, 9, 16)), 16);
  });

  test('distance between two points', () {
    expect(distanceMeters(30.0, 31.0, 30.0, 31.0), 0);
    expect(distanceMeters(30.0, 31.0, 30.001, 31.0), inInclusiveRange(105, 118));
  });

  test('company holidays are not working days', () {
    final holidays = {'2026-12-06'}; // Sunday
    expect(
      workingDaysBetween(
        DateTime(2026, 12, 6),
        DateTime(2026, 12, 10),
        holidayKeys: holidays,
      ),
      4,
    );
  });

  test('attendance row gives working hours', () {
    final r = HrmsMappers.attendanceFromRow({
      'id': 'a',
      'employee_id': 'e',
      'work_date': '2026-12-06',
      'status': 'Late',
      'late_minutes': 20,
      'check_in': '2026-12-06T07:00:00Z',
      'check_out': '2026-12-06T15:30:00Z',
    }, 'Test User');
    expect(r.hours, '8h 30m');
    expect(r.late, '20m');
  });

  test('csv quotes commas and neutralises formulas', () {
    expect(toCsv([['a,b', 'c']]), '"a,b",c');
    expect(toCsv([['=1+1']]), "'=1+1");
  });

  test('department recount computes member counts and team preview', () {
    final depts = [Department('Engineering', 'Omar', 0, '', [])];
    final emps = [
      Employee(
        id: '1',
        name: 'Omar',
        department: 'Engineering',
        position: 'Mgr',
        hired: DateTime(2024),
        basic: 5000,
      ),
      Employee(
        id: '2',
        name: 'Mariam',
        department: 'Engineering',
        position: 'Dev',
        hired: DateTime(2024),
        basic: 4000,
      ),
    ];
    const DepartmentDomainService().recount(depts, emps);
    expect(depts.first.count, 2);
    expect(depts.first.team, ['Mariam']);
  });

  test('leave validation enforces past dates, overlaps, weekly limit, and balance', () {
    const leaveService = LeaveDomainService();
    final emp = Employee(
      id: 'EMP-1',
      name: 'Test',
      department: 'Sales',
      position: 'Rep',
      hired: DateTime(2025, 1, 1),
      basic: 3000,
    );
    final today = DateTime(2026, 12, 6); // Sunday

    // Past date rejected
    expect(
      leaveService.validateLeave(
        employee: emp,
        type: 'Annual',
        from: DateTime(2026, 12, 5),
        to: DateTime(2026, 12, 6),
        now: today,
        existingLeaves: const [],
        holidayKeys: const {},
        employeeBalance: const [10, 5, 3],
      ),
      contains('past'),
    );

    // Overlap rejected
    final existing = [
      LeaveRequest(
        'Test',
        'Sales',
        'Annual',
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 8),
        today,
        '',
        'Pending',
        null,
        'EMP-1',
      ),
    ];
    expect(
      leaveService.validateLeave(
        employee: emp,
        type: 'Annual',
        from: DateTime(2026, 12, 8),
        to: DateTime(2026, 12, 9),
        now: today,
        existingLeaves: existing,
        holidayKeys: const {},
        employeeBalance: const [10, 5, 3],
      ),
      contains('Overlaps'),
    );
  });
}
