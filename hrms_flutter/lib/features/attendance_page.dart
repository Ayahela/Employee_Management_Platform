import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/month_calendar.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  late DateTime _date = AppScope.of(context).today;

  void _adjust(AppState state, AttendanceRecord r) {
    String value(String s) => s == '-' ? '' : s;
    formDialog(
      context,
      title: 'Adjust attendance record',
      subtitle: '${r.name}. Changes are logged and need authorization.',
      submitLabel: 'Save adjustment',
      fields: [
        Field('in', 'Check-in', type: FieldType.time, initial: value(r.checkIn)),
        Field('out', 'Check-out', type: FieldType.time, initial: value(r.checkOut)),
        const Field('reason', 'Reason for adjustment', type: FieldType.multiline, required: true),
        const Field('approver', 'Authorized by (manager name)', required: true),
      ],
      // Enforce authorization and recalculate hours on the server.
      onSubmit: (v) {
        state.update(() {
          r.checkIn = v['in']!.isEmpty ? '-' : v['in']!;
          r.checkOut = v['out']!.isEmpty ? '-' : v['out']!;
          r.hours = 'Recalculating';
        });
        toast('Adjustment recorded');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    String department(String name) {
      final m = state.employees.where((e) => e.name == name);
      return m.isEmpty ? '-' : m.first.department;
    }

    String id(String name) {
      final m = state.employees.where((e) => e.name == name);
      return m.isEmpty ? '-' : m.first.id;
    }

    return PageBody(
      title: 'Attendance',
      subtitle: '${formatDate(_date)} · daily overview',
      actions: [
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today, size: 16),
          label: const Text('Select date'),
          onPressed: () async {
            final picked = await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(2025), lastDate: state.today);
            if (picked != null && mounted) setState(() => _date = picked);
          },
        ),
        FilledButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export report')),
      ],
      children: [
        const StatGrid([
          StatData('Present today', '214', 'Includes late arrivals', AppColors.success),
          StatData('Absent today', '9', '3 without notice', AppColors.danger),
          StatData('Late employees', '11', 'After 09:15', AppColors.warning),
          StatData('On leave', '13', 'Approved', AppColors.secondary),
          StatData('Attendance rate', '90.7%', '214 of 236 active', AppColors.success),
        ]),
        Columns(minWidth: 400, children: [
          const AppCard(
            title: 'Daily attendance overview',
            note: 'Check-in time',
            child: BarChart([('<8:30', 38), ('8:30', 121), ('9:00', 44), ('9:15', 7), ('9:30+', 4)]),
          ),
          AppCard(
            title: 'November 2026',
            note: 'Green present · orange late spike · red high absence',
            child: MonthCalendar(
              month: DateTime(2026, 11),
              selectedDay: _date.year == 2026 && _date.month == 11 ? _date.day : null,
              onSelect: (d) {
                if (d <= state.today.day) setState(() => _date = DateTime(2026, 11, d));
              },
              marks: {
                for (var d = 1; d <= 26; d++)
                  if (DateTime(2026, 11, d).weekday != DateTime.friday && DateTime(2026, 11, d).weekday != DateTime.saturday)
                    d: d == 4 || d == 17 ? ('Late spike', 'Late') : (d == 11 ? ('High absence', 'Absent') : ('Mostly present', 'Present')),
              },
            ),
          ),
        ]),
        AppTable<AttendanceRecord>(
          title: 'Attendance records',
          rows: state.attendance,
          minWidth: 1180,
          searchText: (r) => '${r.name} ${id(r.name)}',
          filters: [
            TableFilter('Department', state.departmentNames, (r) => department(r.name)),
            TableFilter('Status', const ['Present', 'Late', 'Absent', 'On leave'], (r) => r.status),
          ],
          columns: [
            Col('Employee', (r) => PersonCell(r.name), flex: 18, sort: (r) => r.name),
            Col('Employee ID', (r) => textCell(id(r.name)), sort: (r) => id(r.name)),
            Col('Department', (r) => textCell(department(r.name)), flex: 13, sort: (r) => department(r.name)),
            Col('Check-in', (r) => textCell(r.checkIn), flex: 8, sort: (r) => r.checkIn),
            Col('Check-out', (r) => textCell(r.checkOut), flex: 8, sort: (r) => r.checkOut),
            Col('Hours', (r) => textCell(r.hours), flex: 8),
            Col('Late by', (r) => textCell(r.late), flex: 6),
            Col('Status', (r) => StatusBadge(r.status), flex: 9, sort: (r) => r.status),
            Col(
              'Actions',
              (r) => Wrap(spacing: 4, runSpacing: 4, children: [
                SmallButton('View', () => detailDialog(context, 'Attendance details', r.name, [
                      ('Check-in', r.checkIn), ('Check-out', r.checkOut), ('Working hours', r.hours),
                      ('Late duration', r.late), ('Status', r.status), ('Source', 'Web check-in'),
                    ])),
                SmallButton('Adjust', () => _adjust(state, r)),
              ]),
              flex: 13,
            ),
          ],
        ),
      ],
    );
  }
}
