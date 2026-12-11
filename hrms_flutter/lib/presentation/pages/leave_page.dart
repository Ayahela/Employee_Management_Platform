import 'package:flutter/material.dart';

import '../../core/config/turso_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/month_calendar.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/leave_request.dart';
import '../extensions/employee_photo_x.dart';
import '../forms/hr_forms.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class LeavePage extends StatefulWidget {
  const LeavePage({super.key});

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  int _tab = 0;
  late DateTime _month = DateTime(
    AppScope.of(context).today.year,
    AppScope.of(context).today.month,
  );

  void _details(AppState state, LeaveRequest l) {
    Future<void> decide(BuildContext dialog, String status) async {
      Navigator.pop(dialog);
      final error = await state.reviewLeave(l, status);
      toast(error ?? 'Leave request ${status.toLowerCase()}');
    }

    detailDialog(
      context,
      'Leave request',
      '${l.name} · ${l.department}',
      [
        ('Leave type', l.type),
        ('Status', l.status),
        ('Start date', formatDate(l.from)),
        ('End date', formatDate(l.to)),
        (
          'Number of days',
          '${l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays)}',
        ),
        ('Requested on', formatDate(l.requested)),
        ('Reason', l.reason.isEmpty ? 'Not given' : l.reason),
      ],
      actions: (c) => [
        OutlinedButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Close'),
        ),
        if (l.status == 'Pending') ...[
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB93434)),
            onPressed: () => decide(c, 'Rejected'),
            child: const Text('Reject'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0C6B45)),
            onPressed: () => decide(c, 'Approved'),
            child: const Text('Approve'),
          ),
        ],
      ],
    );
  }

  void _adjustBalance(AppState state, Employee e) {
    final b = state.balanceOf(e);
    formDialog(
      context,
      title: 'Adjust leave balance',
      subtitle: '${e.name} · days left in ${state.today.year}',
      fields: [
        Field('annual', 'Annual leave days', type: FieldType.number, initial: '${b[0]}', required: true),
        Field('sick', 'Sick leave days', type: FieldType.number, initial: '${b[1]}', required: true),
        Field('emergency', 'Emergency leave days', type: FieldType.number, initial: '${b[2]}', required: true),
        const Field('reason', 'Reason for change', type: FieldType.multiline, required: true),
      ],
      validate: (v) {
        for (final k in ['annual', 'sick', 'emergency']) {
          final n = int.tryParse(v[k]!);
          if (n == null || n < 0) return 'Balances must be whole numbers, zero or more.';
        }
        return null;
      },
      onSubmit: (v) async {
        final error = await state.saveBalance(
          e,
          [int.parse(v['annual']!), int.parse(v['sick']!), int.parse(v['emergency']!)],
          v['reason']!,
        );
        toast(error ?? 'Leave balance updated');
      },
    );
  }

  void _addHoliday(AppState state) {
    formDialog(
      context,
      title: 'Add company holiday',
      subtitle: 'Holidays are not counted as leave days or absences.',
      submitLabel: 'Add holiday',
      fields: const [
        Field('date', 'Date', type: FieldType.date, required: true),
        Field('name', 'Holiday name', required: true),
      ],
      onSubmit: (v) async {
        final error = await state.addHoliday(DateTime.parse(v['date']!), v['name']!);
        toast(error ?? 'Holiday added');
      },
    );
  }

  int _unpaidTaken(AppState state, Employee e) => state.leaves
      .where(
        (l) =>
            l.status == 'Approved' &&
            l.type == 'Unpaid' &&
            l.from.year == state.today.year &&
            (l.employeeId != null ? l.employeeId == e.storageKey : l.name == e.name),
      )
      .fold<int>(
        0,
        (a, l) => a + l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays),
      );

  /// Holidays in green, approved leave in blue, requests still waiting in orange.
  Map<int, (String, String)> _marks(AppState state) {
    final marks = <int, (String, String)>{};
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    for (var d = 1; d <= days; d++) {
      final date = DateTime(_month.year, _month.month, d);
      final holiday = state.holidayName(date);
      if (holiday != null) {
        marks[d] = (holiday, 'Completed');
        continue;
      }
      if (!state.isWorkingDay(date)) continue;
      final approved = <String>[];
      final waiting = <String>[];
      for (final l in state.leaves) {
        if (l.status == 'Rejected' ||
            date.isBefore(dateOnly(l.from)) ||
            date.isAfter(dateOnly(l.to))) {
          continue;
        }
        (l.status == 'Approved' ? approved : waiting).add(l.name);
      }
      if (approved.isNotEmpty) {
        marks[d] = ('On leave: ${approved.join(', ')}', 'On leave');
      } else if (waiting.isNotEmpty) {
        marks[d] = ('Waiting for a decision: ${waiting.join(', ')}', 'Pending');
      }
    }
    return marks;
  }

  Widget _calendarTab(AppState state) {
    final first = DateTime(_month.year, _month.month, 1);
    final last = DateTime(_month.year, _month.month + 1, 0);
    final inMonth = [
      for (final l in state.leaves)
        if (l.status != 'Rejected' && !l.to.isBefore(first) && !l.from.isAfter(last)) l,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title: 'Leave calendar: ${monthName(_month)}',
          note: 'Green holiday · blue approved leave · orange waiting',
          child: Column(
            children: [
              MonthNav(month: _month, onChange: (m) => setState(() => _month = m)),
              MonthCalendar(month: _month, marks: _marks(state), weekendDays: state.weekendDays),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppTable<LeaveRequest>(
          title: 'Leave in ${monthName(_month)}',
          rows: inMonth,
          minWidth: 800,
          searchText: (l) => l.name,
          columns: [
            Col('Employee', (l) => PersonCell(l.name), flex: 17, sort: (l) => l.name),
            Col('Leave type', (l) => textCell(l.type), flex: 9, sort: (l) => l.type),
            Col('Start', (l) => textCell(formatDate(l.from)), sort: (l) => l.from),
            Col('End', (l) => textCell(formatDate(l.to)), sort: (l) => l.to),
            Col(
              'Days',
              (l) => textCell('${l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays)}'),
              flex: 5,
              sort: (l) => l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays),
            ),
            Col('Status', (l) => StatusBadge(l.status), flex: 9, sort: (l) => l.status),
          ],
        ),
      ],
    );
  }

  Widget _holidaysTab(AppState state) {
    const dayNames = {
      1: 'Monday',
      2: 'Tuesday',
      3: 'Wednesday',
      4: 'Thursday',
      5: 'Friday',
      6: 'Saturday',
      7: 'Sunday',
    };
    return AppTable<Holiday>(
      title: 'Company holidays',
      note: 'Not counted as leave days or absences',
      rows: state.holidays,
      minWidth: 640,
      searchText: (h) => h.name,
      columns: [
        Col('Date', (h) => textCell(formatDate(h.date)), flex: 10, sort: (h) => h.date),
        Col('Day', (h) => textCell(dayNames[h.date.weekday]!), flex: 10),
        Col('Holiday', (h) => textCell(h.name), flex: 20, sort: (h) => h.name),
        Col(
          'Actions',
          (h) => SmallButton(
            'Delete',
            () => confirmDialog(
              context,
              title: 'Delete holiday?',
              message: '${h.name} on ${formatDate(h.date)} will be removed from the calendar.',
              confirmLabel: 'Delete',
              danger: true,
              onConfirm: () async {
                final error = await state.removeHoliday(h);
                toast(error ?? 'Holiday removed');
              },
            ),
            danger: true,
          ),
          flex: 8,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final live = TursoConfig.configured;
    final thisMonth = [
      for (final l in state.leaves)
        if (!live || (l.requested.year == state.today.year && l.requested.month == state.today.month)) l,
    ];
    int count(String s) => thisMonth.where((l) => l.status == s).length;
    final pending = state.pendingLeaves;
    final approved = (live ? 0 : 47) + count('Approved');
    final rejected = (live ? 0 : 6) + count('Rejected');

    return PageBody(
      title: 'Leave Management',
      subtitle: 'Review employee leave requests, balances, calendar and holidays.',
      actions: [
        OutlinedButton.icon(
          onPressed: state.loading ? null : state.load,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
        if (_tab == 3)
          FilledButton(
            onPressed: () => _addHoliday(state),
            child: const Text('Add holiday'),
          ),
      ],
      children: [
        if (state.leaveError != null)
          AppCard(
            child: Text(
              'Leave data could not be loaded: ${state.leaveError}',
              style: const TextStyle(color: Color(0xFFB93434), fontWeight: FontWeight.w600),
            ),
          ),
        PageTabs(
          labels: const ['Requests', 'Leave balances', 'Leave calendar', 'Company holidays'],
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
        ),
        if (_tab == 0) ...[
          StatGrid([
            StatData('Total requests', live ? '${thisMonth.length}' : '${pending + approved + rejected}', 'This month'),
            StatData('Pending', '$pending', 'Awaiting decision', AppColors.warning),
            StatData('Approved', '$approved', 'This month', AppColors.success),
            StatData('Rejected', '$rejected', 'This month', AppColors.danger),
          ]),
          AppTable<LeaveRequest>(
            title: 'Leave requests',
            rows: state.leaves,
            minWidth: 1220,
            searchText: (l) => l.name,
            filters: [
              TableFilter('Type', AppConstants.leaveTypes, (l) => l.type),
              TableFilter('Status', const ['Pending', 'Approved', 'Rejected'], (l) => l.status),
            ],
            columns: [
              Col('Employee', (l) => PersonCell(l.name), flex: 17, sort: (l) => l.name),
              Col('Department', (l) => textCell(l.department), flex: 13, sort: (l) => l.department),
              Col('Leave type', (l) => textCell(l.type), flex: 9, sort: (l) => l.type),
              Col('Start', (l) => textCell(formatDate(l.from)), sort: (l) => l.from),
              Col('End', (l) => textCell(formatDate(l.to)), sort: (l) => l.to),
              Col(
                'Days',
                (l) => textCell('${l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays)}'),
                flex: 5,
                sort: (l) => l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays),
              ),
              Col('Requested', (l) => textCell(formatDate(l.requested)), sort: (l) => l.requested),
              Col('Status', (l) => StatusBadge(l.status), flex: 9, sort: (l) => l.status),
              Col(
                'Actions',
                (l) => Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    SmallButton('Details', () => _details(state, l)),
                    if (l.status == 'Pending') ...[
                      SmallButton('Approve', () => decideLeave(context, state, l, 'Approved')),
                      SmallButton('Reject', () => decideLeave(context, state, l, 'Rejected'), danger: true),
                    ],
                  ],
                ),
                flex: 20,
              ),
            ],
          ),
        ] else if (_tab == 1)
          AppTable<Employee>(
            title: 'Leave balances (days left in ${state.today.year})',
            rows: state.employees,
            searchText: (e) => e.name,
            columns: [
              Col('Employee', (e) => PersonCell(e.name, subtitle: e.department, image: e.photo), flex: 20, sort: (e) => e.name),
              Col('Annual (of 21)', (e) => textCell('${state.balanceOf(e)[0]}')),
              Col('Sick (of 10)', (e) => textCell('${state.balanceOf(e)[1]}')),
              Col('Emergency (of 5)', (e) => textCell('${state.balanceOf(e)[2]}')),
              Col('Unpaid taken', (e) => textCell('${_unpaidTaken(state, e)}')),
              Col('Actions', (e) => SmallButton('Adjust balance', () => _adjustBalance(state, e)), flex: 13),
            ],
          )
        else if (_tab == 2)
          _calendarTab(state)
        else
          _holidaysTab(state),
      ],
    );
  }
}
