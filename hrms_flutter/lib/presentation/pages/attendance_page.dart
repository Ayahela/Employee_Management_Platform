import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/services/download_service.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/utils/geo_utils.dart';
import '../../core/services/location_service.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/attendance.dart';
import '../../core/config/turso_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/month_calendar.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late DateTime _date = AppScope.of(context).today;
  late DateTime _calMonth = DateTime(_date.year, _date.month);
  late DateTime _reportMonth = DateTime(_date.year, _date.month);
  int _tab = 0;
  Employee? _employee;
  bool _busy = false;

  // ------------------------------------------------------------ month / date

  Future<void> _setDate(AppState state, DateTime d) async {
    await state.ensureAttendanceMonth(d);
    if (!mounted) return;
    setState(() {
      _date = d;
      _calMonth = DateTime(d.year, d.month);
    });
  }

  Future<void> _setCalMonth(AppState state, DateTime m) async {
    await state.ensureAttendanceMonth(m);
    if (mounted) setState(() => _calMonth = m);
  }

  Future<void> _setReportMonth(AppState state, DateTime m) async {
    await state.ensureAttendanceMonth(m);
    if (mounted) setState(() => _reportMonth = m);
  }

  // ------------------------------------------------------------ check in / out

  /// Read the GPS, compare it with the office and then check in or out.
  Future<void> _clock(AppState state, {required bool checkIn}) async {
    final e = _employee;
    if (e == null) {
      toast('Choose an employee first');
      return;
    }
    final s = state.attendanceSettings;
    final dayOptions = [for (final d in sundayFirstWeekdays) weekdayNameFromNumber(d)];
    final initialWeekends = [
      for (final d in sundayFirstWeekdays)
        if (s.weekendDays.contains(d)) weekdayNameFromNumber(d),
    ].join(',');
    if (s.gpsRequired && !s.hasOffice) {
      toast('The office location is not set. Open Settings and set it first.');
      return;
    }
    setState(() => _busy = true);
    try {
      GeoFix? fix;
      int? distance;
      var verified = false;
      try {
        fix = await currentLocation();
      } catch (err) {
        if (s.gpsRequired) {
          toast('$err');
          return;
        }
      }
      if (fix != null && s.hasOffice) {
        distance = distanceMeters(fix.lat, fix.lng, s.officeLat!, s.officeLng!).round();
        verified = distance <= s.radiusM;
      }
      if (s.gpsRequired && !verified) {
        toast(distance == null ? 'Could not verify your distance from ${s.officeName}.' : 'You are $distance m from ${s.officeName}. The allowed distance is ${s.radiusM} m.');
        return;
      }
      final error = checkIn
          ? await state.checkIn(e, fix: fix, distance: distance, verified: verified)
          : await state.checkOut(e, fix: fix, distance: distance, verified: verified);
      toast(error ?? (checkIn ? '${e.name} checked in' : '${e.name} checked out'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _clockCard(AppState state) {
    final s = state.attendanceSettings;
    final dayOptions = [for (final d in sundayFirstWeekdays) weekdayNameFromNumber(d)];
    final initialWeekends = [
      for (final d in sundayFirstWeekdays)
        if (s.weekendDays.contains(d)) weekdayNameFromNumber(d),
    ].join(',');
    final e = _employee;
    final record = e == null ? null : state.todayRecordOf(e);
    final canIn = e != null && record == null && !state.approvedLeaveOn(e, state.today) && !_busy;
    final canOut = record != null && record.checkOutAt == null && !_busy;
    final String status;
    if (e == null) {
      status = 'Choose who is checking in.';
    } else if (record == null) {
      status = state.approvedLeaveOn(e, state.today) ? 'On approved leave today.' : 'Not checked in today.';
    } else if (record.checkOutAt == null) {
      status = 'Checked in at ${record.checkIn}${record.status == 'Late' ? ' (late by ${record.late})' : ''}.';
    } else {
      status = 'Checked in ${record.checkIn}, out ${record.checkOut}. Worked ${record.hours}.';
    }
    final active = [for (final x in state.employees) if (x.status == 'Active') x];
    return AppCard(
      title: 'Check in / check out',
      note: s.hasOffice ? '${s.officeName} · within ${s.radiusM} m${s.gpsRequired ? '' : ' (GPS optional)'}' : 'Office location not set',
      child: Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
        DropdownMenu<Employee>(
          width: 320,
          enableFilter: true,
          requestFocusOnTap: true,
          label: const Text('Employee'),
          dropdownMenuEntries: [for (final x in active) DropdownMenuEntry<Employee>(value: x, label: '${x.name} · ${x.id}')],
          onSelected: (x) => setState(() => _employee = x),
        ),
        FilledButton.icon(
          onPressed: canIn ? () => _clock(state, checkIn: true) : null,
          icon: const Icon(Icons.login, size: 18),
          label: const Text('Check in'),
        ),
        OutlinedButton.icon(
          onPressed: canOut ? () => _clock(state, checkIn: false) : null,
          icon: const Icon(Icons.logout, size: 18),
          label: const Text('Check out'),
        ),
        if (_busy) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        Text(status, style: const TextStyle(color: AppColors.textMuted)),
      ]),
    );
  }

  // ------------------------------------------------------------ settings

  void _settings(AppState state) {
    final s = state.attendanceSettings;
    final dayOptions = [for (final d in sundayFirstWeekdays) weekdayNameFromNumber(d)];
    final initialWeekends = [
      for (final d in sundayFirstWeekdays)
        if (s.weekendDays.contains(d)) weekdayNameFromNumber(d),
    ].join(',');
    formDialog(
      context,
      title: 'Attendance settings',
      subtitle: 'Work hours, lateness rule and the office location used for GPS verification.',
      fields: [
        Field('start', 'Work day starts', type: FieldType.time, initial: formatMinutes(s.startMinutes), required: true),
        Field('grace', 'Grace period (minutes)', type: FieldType.number, initial: '${s.graceMinutes}', required: true),
        Field('hours', 'Work hours per day', type: FieldType.number, initial: '${s.workHours}', required: true),
        Field('radius', 'Allowed distance (metres)', type: FieldType.number, initial: '${s.radiusM}', required: true),
        Field('office', 'Office name', initial: s.officeName, required: true),
        Field('lat', 'Office latitude', type: FieldType.number, initial: s.officeLat?.toString() ?? ''),
        Field('lng', 'Office longitude', type: FieldType.number, initial: s.officeLng?.toString() ?? ''),
        Field('tracking', 'Count absences from', type: FieldType.date, initial: s.trackingStart == null ? '' : isoDate(s.trackingStart!)),
        Field('gps', 'GPS verification', type: FieldType.choice, options: const ['Required', 'Optional'], initial: s.gpsRequired ? 'Required' : 'Optional'),
        Field('weekends', 'Weekend days', type: FieldType.multiChoice, options: dayOptions, initial: initialWeekends),
      ],
      validate: (v) {
        final grace = int.tryParse(v['grace']!);
        final radius = int.tryParse(v['radius']!);
        final hours = double.tryParse(v['hours']!);
        if (grace == null || grace < 0) return 'Grace period must be a whole number of minutes.';
        if (radius == null || radius < 10) return 'The allowed distance must be at least 10 metres.';
        if (hours == null || hours <= 0 || hours > 24) return 'Work hours must be between 0 and 24.';
        final lat = double.tryParse(v['lat']!);
        final lng = double.tryParse(v['lng']!);
        if ((v['lat']!.isEmpty) != (v['lng']!.isEmpty)) return 'Enter both latitude and longitude, or leave both empty.';
        if (v['lat']!.isNotEmpty && (lat == null || lat < -90 || lat > 90)) return 'Latitude must be between -90 and 90.';
        if (v['lng']!.isNotEmpty && (lng == null || lng < -180 || lng > 180)) return 'Longitude must be between -180 and 180.';
        if (v['gps'] == 'Required' && v['lat']!.isEmpty) return 'GPS is required, so the office location must be set.';
        final chosenWeekends = v['weekends']!.split(',').where((e) => e.isNotEmpty).length;
        if (chosenWeekends >= 7) return 'At least one working day is required per week.';
        return null;
      },
      onSubmit: (v) async {
        final parts = v['start']!.split(':');
        final chosenNames = v['weekends']!.split(',').where((e) => e.isNotEmpty).toSet();
        final weekendDays = {
          for (final d in sundayFirstWeekdays)
            if (chosenNames.contains(weekdayNameFromNumber(d))) d,
        };
        final error = await state.saveAttendanceSettings(AttendanceSettings(
          startMinutes: int.parse(parts[0]) * 60 + int.parse(parts[1]),
          graceMinutes: int.parse(v['grace']!),
          workHours: double.parse(v['hours']!),
          officeName: v['office']!,
          officeLat: double.tryParse(v['lat']!),
          officeLng: double.tryParse(v['lng']!),
          radiusM: int.parse(v['radius']!),
          gpsRequired: v['gps'] == 'Required',
          trackingStart: DateTime.tryParse(v['tracking']!),
          weekendDays: weekendDays,
        ));
        toast(error ?? 'Attendance settings saved');
      },
    );
  }

  /// Use the position of this device as the office (HR stands in the office and clicks).
  void _setOfficeHere(AppState state) {
    confirmDialog(
      context,
      title: 'Set the office to your current location?',
      message: 'Do this while you are inside the office. Employees will have to be within ${state.attendanceSettings.radiusM} m of this point to check in.',
      confirmLabel: 'Use my location',
      onConfirm: () async {
        try {
          final fix = await currentLocation();
          final error = await state.saveAttendanceSettings(state.attendanceSettings.copyWith(officeLat: fix.lat, officeLng: fix.lng));
          toast(error ?? 'Office location saved');
        } catch (err) {
          toast('$err');
        }
      },
    );
  }

  // ------------------------------------------------------------ adjust

  void _adjust(AppState state, AttendanceRecord r) {
    String value(String s) => s == '-' ? '' : s;
    formDialog(
      context,
      title: r.dbId == null && r.status != 'Present' && r.status != 'Late' ? 'Add attendance record' : 'Adjust attendance record',
      subtitle: '${r.name} · ${formatDate(r.date ?? _date)}. Changes are marked as adjusted.',
      submitLabel: 'Save adjustment',
      fields: [
        Field('in', 'Check-in', type: FieldType.time, initial: value(r.checkIn), required: true),
        Field('out', 'Check-out', type: FieldType.time, initial: value(r.checkOut)),
        const Field('reason', 'Reason for adjustment', type: FieldType.multiline, required: true),
        const Field('approver', 'Authorized by (manager name)', required: true),
      ],
      validate: (v) => v['out']!.isNotEmpty && v['out']!.compareTo(v['in']!) < 0 ? 'Check-out must be after check-in.' : null,
      onSubmit: (v) async {
        final error = await state.adjustAttendance(r, r.date ?? _date,
            checkInTime: v['in']!, checkOutTime: v['out']!, reason: v['reason']!, approver: v['approver']!);
        toast(error ?? 'Adjustment recorded');
      },
    );
  }

  // ------------------------------------------------------------ export

  void _download(String name, List<List<String>> rows) {
    try {
      downloadText(name, '﻿${toCsv(rows)}');
    } catch (_) {
      toast('Download is only available in the browser');
    }
  }

  void _exportDaily(AppState state, List<AttendanceRecord> rows) {
    _download('attendance_${isoDate(_date)}.csv', [
      ['Employee', 'Employee ID', 'Department', 'Date', 'Check-in', 'Check-out', 'Hours', 'Late by', 'Status', 'Distance from office (m)'],
      for (final r in rows)
        [
          r.name,
          _employeeOf(state, r)?.id ?? '',
          _employeeOf(state, r)?.department ?? '',
          isoDate(r.date ?? _date),
          r.checkIn,
          r.checkOut,
          r.hours,
          r.late,
          r.status,
          r.inDistanceM?.toString() ?? '',
        ],
    ]);
  }

  void _exportMonthly(List<AttendanceSummary> data) {
    _download('attendance_${_reportMonth.year}-${_reportMonth.month.toString().padLeft(2, '0')}.csv', [
      ['Employee', 'Employee ID', 'Department', 'Working days', 'Present', 'Late days', 'Absent', 'On leave', 'Hours worked', 'Attendance rate'],
      for (final s in data)
        [
          s.name,
          s.id,
          s.department,
          '${s.workingDays}',
          '${s.present}',
          '${s.lateDays}',
          '${s.absent}',
          '${s.onLeave}',
          formatDuration(s.hours),
          s.rate == null ? '-' : '${(s.rate! * 100).toStringAsFixed(1)}%',
        ],
    ]);
  }

  // ------------------------------------------------------------ build

  Employee? _employeeOf(AppState state, AttendanceRecord r) => state.employees
      .where((e) => r.employeeId != null ? e.storageKey == r.employeeId : e.name == r.name)
      .firstOrNull;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final daily = _tab == 0;
    return PageBody(
      title: 'Attendance',
      subtitle: daily ? '${formatDate(_date)} · daily overview' : '${monthName(_reportMonth)} · monthly report',
      actions: [
        if (daily)
          OutlinedButton.icon(
            icon: const Icon(Icons.calendar_today, size: 16),
            label: const Text('Select date'),
            onPressed: () async {
              final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2025), lastDate: state.today);
              if (picked != null && mounted) _setDate(state, picked);
            },
          ),
        OutlinedButton.icon(
          icon: const Icon(Icons.my_location, size: 16),
          label: const Text('Set office here'),
          onPressed: () => _setOfficeHere(state),
        ),
        OutlinedButton.icon(icon: const Icon(Icons.settings, size: 16), label: const Text('Settings'), onPressed: () => _settings(state)),

      ],
      children: [
        if (state.attendanceError != null)
          AppCard(
            child: Text(
              'Attendance data could not be loaded: ${state.attendanceError}\nRun the Turso database schema is configured if you have not yet.',
              style: const TextStyle(color: Color(0xFFB93434), fontWeight: FontWeight.w600),
            ),
          ),
        PageTabs(labels: const ['Daily', 'Monthly report'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        if (daily) ..._dailyView(state) else ..._monthlyView(state),
      ],
    );
  }

  List<Widget> _dailyView(AppState state) {
    final s = state.attendanceSettings;
    final dayOptions = [for (final d in sundayFirstWeekdays) weekdayNameFromNumber(d)];
    final initialWeekends = [
      for (final d in sundayFirstWeekdays)
        if (s.weekendDays.contains(d)) weekdayNameFromNumber(d),
    ].join(',');
    final rows = state.attendanceOn(_date);
    int count(bool Function(AttendanceRecord) test) => rows.where(test).length;
    final checkedIn = count((r) => r.status == 'Present' || r.status == 'Late');
    final lateCount = count((r) => r.status == 'Late');
    final absent = count((r) => r.status == 'Absent');
    final onLeave = count((r) => r.status == 'On leave');
    final expected = checkedIn + absent;

    // Check-in time buckets, relative to the start time and grace period.
    final start = s.startMinutes;
    final lateAfter = start + s.graceMinutes;
    final buckets = [0, 0, 0, 0, 0];
    for (final r in rows) {
      final t = r.checkInAt;
      if (t == null) continue;
      final m = t.hour * 60 + t.minute;
      buckets[m < start - 30 ? 0 : m < start ? 1 : m < lateAfter ? 2 : m < lateAfter + 15 ? 3 : 4]++;
    }
    final earlyCut = (start - 30).clamp(0, 1439);
    final lateCut = (lateAfter + 15).clamp(0, 1439);
    final labels = ['<${formatMinutes(earlyCut)}', formatMinutes(earlyCut), formatMinutes(start.clamp(0, 1439)), formatMinutes(lateAfter.clamp(0, 1439)), '${formatMinutes(lateCut)}+'];

    // Calendar colours: red when many are absent, orange for a late spike, green otherwise.
    final marks = <int, (String, String)>{};
    final days = DateTime(_calMonth.year, _calMonth.month + 1, 0).day;
    for (var d = 1; d <= days; d++) {
      final date = DateTime(_calMonth.year, _calMonth.month, d);
      final holiday = state.holidayName(date);
      if (holiday != null) {
        marks[d] = (holiday, 'Scheduled');
        continue;
      }
      if (date.isAfter(state.today) || !state.isWorkingDay(date)) continue;
      if (!TursoConfig.configured && !sameDay(date, state.today)) continue;
      final day = state.attendanceOn(date);
      final c = day.where((r) => r.status == 'Present' || r.status == 'Late').length;
      final l = day.where((r) => r.status == 'Late').length;
      final a = day.where((r) => r.status == 'Absent').length;
      if (c + a == 0) continue;
      marks[d] = a * 5 >= c + a
          ? ('High absence: $a absent', 'Absent')
          : (c > 0 && l * 4 >= c ? ('Late spike: $l late', 'Late') : ('$c present', 'Present'));
    }

    return [

      StatGrid([
        StatData('Present', '$checkedIn', 'Includes late arrivals', AppColors.success),
        StatData('Absent', '$absent', 'No check-in and no leave', AppColors.danger),
        StatData('Late employees', '$lateCount', 'After ${formatMinutes(lateAfter)}', AppColors.warning),
        StatData('On leave', '$onLeave', 'Approved', AppColors.secondary),
        StatData('Attendance rate', !state.isWorkingDay(_date) || expected == 0 ? '-' : '${(checkedIn * 100 / expected).toStringAsFixed(1)}%', !state.isWorkingDay(_date) ? 'Not a working day' : '$checkedIn of $expected expected', AppColors.success),
      ]),
      Columns(minWidth: 400, children: [
        AppCard(
          title: 'Daily attendance overview',
          note: 'Check-in time',
          child: BarChart([for (var i = 0; i < 5; i++) (labels[i], buckets[i].toDouble())]),
        ),
        AppCard(
          title: monthName(_calMonth),
          note: 'Green present · orange late spike · red high absence · blue holiday',
          child: Column(children: [
            MonthNav(month: _calMonth, last: state.today, onChange: (m) => _setCalMonth(state, m)),
            MonthCalendar(
              month: _calMonth,
              selectedDay: _date.year == _calMonth.year && _date.month == _calMonth.month ? _date.day : null,
              onSelect: (d) {
                final picked = DateTime(_calMonth.year, _calMonth.month, d);
                if (!picked.isAfter(state.today)) _setDate(state, picked);
              },
              marks: marks,
              weekendDays: state.weekendDays,
            ),
          ]),
        ),
      ]),
      AppTable<AttendanceRecord>(
        title: 'Attendance records',
        rows: rows,
        minWidth: 1320,
        searchText: (r) => '${r.name} ${_employeeOf(state, r)?.id ?? ''}',
        filters: [
          TableFilter('Department', state.departmentNames, (r) => _employeeOf(state, r)?.department ?? '-'),
          TableFilter('Status', const ['Present', 'Late', 'Absent', 'On leave'], (r) => r.status),
        ],
        columns: [
          Col('Employee', (r) => PersonCell(r.name), flex: 18, sort: (r) => r.name),
          Col('Employee ID', (r) => textCell(_employeeOf(state, r)?.id ?? '-'), sort: (r) => _employeeOf(state, r)?.id ?? ''),
          Col('Department', (r) => textCell(_employeeOf(state, r)?.department ?? '-'), flex: 13, sort: (r) => _employeeOf(state, r)?.department ?? ''),
          Col('Check-in', (r) => textCell(r.checkIn), flex: 8, sort: (r) => r.checkIn),
          Col('Check-out', (r) => textCell(r.checkOut), flex: 8, sort: (r) => r.checkOut),
          Col('Hours', (r) => textCell(r.hours), flex: 8),
          Col('Late by', (r) => textCell(r.late), flex: 6),
          Col('Location', (r) => textCell(r.inDistanceM == null ? '-' : '${r.inDistanceM} m · ${r.inVerified ? 'In range' : 'Outside'}'), flex: 11),
          Col('Status', (r) => StatusBadge(r.status), flex: 9, sort: (r) => r.status),
          Col(
            'Actions',
            (r) => Wrap(spacing: 4, runSpacing: 4, children: [
              SmallButton(
                'View',
                () => detailDialog(context, 'Attendance details', r.name, [
                  ('Date', formatDate(r.date ?? _date)),
                  ('Check-in', r.checkIn),
                  ('Check-out', r.checkOut),
                  ('Working hours', r.hours),
                  ('Late duration', r.late),
                  ('Status', r.status),
                  ('Distance from office', r.inDistanceM == null ? 'Not recorded' : '${r.inDistanceM} m (${r.inVerified ? 'inside' : 'outside'} the allowed range)'),
                  ('Source', r.adjusted ? '${r.source} (adjusted by HR)' : r.source),
                ]),
              ),
              if (r.status != 'On leave') SmallButton(r.dbId == null && r.status == 'Absent' ? 'Add' : 'Adjust', () => _adjust(state, r)),
            ]),
            flex: 13,
          ),
        ],
      ),
    ];
  }

  List<Widget> _monthlyView(AppState state) {
    final data = state.monthlySummary(_reportMonth);
    final working = data.fold<int>(0, (a, s) => a + s.workingDays);
    final present = data.fold<int>(0, (a, s) => a + s.present);
    final lateDays = data.fold<int>(0, (a, s) => a + s.lateDays);
    final absent = data.fold<int>(0, (a, s) => a + s.absent);
    final hours = data.fold<Duration>(Duration.zero, (a, s) => a + s.hours);
    return [
      Align(alignment: Alignment.centerLeft, child: MonthNav(month: _reportMonth, last: state.today, onChange: (m) => _setReportMonth(state, m))),
      StatGrid([
        StatData('Attendance rate', working == 0 ? '-' : '${(present * 100 / working).toStringAsFixed(1)}%', '$present of $working expected days', AppColors.success),
        StatData('Late days', '$lateDays', 'Arrivals after the grace period', AppColors.warning),
        StatData('Absent days', '$absent', 'No check-in and no leave', AppColors.danger),
        StatData('Hours worked', '${hours.inHours}h', 'All employees', AppColors.secondary),
      ]),
      AppTable<AttendanceSummary>(
        title: 'Monthly summary by employee',
        rows: data,
        minWidth: 1000,
        searchText: (s) => '${s.name} ${s.id}',
        filters: [TableFilter('Department', state.departmentNames, (s) => s.department)],
        columns: [
          Col('Employee', (s) => PersonCell(s.name), flex: 18, sort: (s) => s.name),
          Col('Department', (s) => textCell(s.department), flex: 13, sort: (s) => s.department),
          Col('Working days', (s) => textCell('${s.workingDays}'), flex: 8, sort: (s) => s.workingDays),
          Col('Present', (s) => textCell('${s.present}'), flex: 7, sort: (s) => s.present),
          Col('Late days', (s) => textCell('${s.lateDays}'), flex: 7, sort: (s) => s.lateDays),
          Col('Absent', (s) => textCell('${s.absent}'), flex: 7, sort: (s) => s.absent),
          Col('On leave', (s) => textCell('${s.onLeave}'), flex: 7, sort: (s) => s.onLeave),
          Col('Hours', (s) => textCell(formatDuration(s.hours)), flex: 9, sort: (s) => s.hours),
          Col('Rate', (s) => textCell(s.rate == null ? '-' : '${(s.rate! * 100).toStringAsFixed(0)}%'), flex: 7, sort: (s) => s.rate ?? -1),
        ],
      ),
    ];
  }
}
