import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import '../widgets/month_calendar.dart';
import 'actions.dart';

class LeavePage extends StatefulWidget {
  const LeavePage({super.key});

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  int _tab = 0;

  void _newRequest(AppState state) {
    formDialog(
      context,
      title: 'New leave request',
      subtitle: 'The weekend is Friday and Saturday.',
      submitLabel: 'Submit request',
      fields: [
        Field('who', 'Employee', type: FieldType.choice, options: [for (final e in state.employees.take(6)) e.name], required: true),
        const Field('type', 'Leave type', type: FieldType.choice, options: leaveTypes, initial: 'Annual'),
        const Field('from', 'Start date', type: FieldType.date, required: true),
        const Field('to', 'End date', type: FieldType.date, required: true),
        const Field('reason', 'Reason', type: FieldType.multiline),
      ],
      validate: (v) => DateTime.parse(v['to']!).isBefore(DateTime.parse(v['from']!)) ? 'End date must be on or after the start date.' : null,
      onSubmit: (v) {
        final e = state.employees.firstWhere((x) => x.name == v['who']);
        state.update(() => state.leaves.insert(0, LeaveRequest(e.name, e.department, v['type']!, DateTime.parse(v['from']!), DateTime.parse(v['to']!), state.today, v['reason']!)));
        toast('Leave request submitted');
      },
    );
  }

  void _details(AppState state, LeaveRequest l) {
    void decide(BuildContext dialog, String status) {
      Navigator.pop(dialog);
      state.update(() => l.status = status);
      toast('Leave request ${status.toLowerCase()}');
    }

    detailDialog(
      context,
      'Leave request',
      '${l.name} · ${l.department}',
      [
        ('Leave type', l.type), ('Status', l.status), ('Start date', formatDate(l.from)), ('End date', formatDate(l.to)),
        ('Number of days', '${l.days}'), ('Requested on', formatDate(l.requested)), ('Reason', l.reason.isEmpty ? 'Not given' : l.reason),
      ],
      actions: (c) => [
        OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
        if (l.status == 'Pending') ...[
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB93434)), onPressed: () => decide(c, 'Rejected'), child: const Text('Reject')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0C6B45)), onPressed: () => decide(c, 'Approved'), child: const Text('Approve')),
        ],
      ],
    );
  }

  void _adjustBalance(AppState state, Employee e) {
    final b = state.balanceOf(e);
    formDialog(
      context,
      title: 'Adjust leave balance',
      subtitle: e.name,
      fields: [
        Field('annual', 'Annual leave days', type: FieldType.number, initial: '${b[0]}', required: true),
        Field('sick', 'Sick leave days', type: FieldType.number, initial: '${b[1]}', required: true),
        Field('emergency', 'Emergency leave days', type: FieldType.number, initial: '${b[2]}', required: true),
        const Field('reason', 'Reason for change', type: FieldType.multiline, required: true),
      ],
      validate: (v) => ['annual', 'sick', 'emergency'].any((k) => int.tryParse(v[k]!) == null) ? 'Balances must be whole numbers.' : null,
      onSubmit: (v) {
        state.update(() => state.balances[e.id] = [int.parse(v['annual']!), int.parse(v['sick']!), int.parse(v['emergency']!)]);
        toast('Leave balance updated');
      },
    );
  }

  Widget _calendar() => AppCard(
        title: 'Company holidays: December 2026',
        child: MonthCalendar(month: DateTime(2026, 12), marks: const {24: ('Company retreat', 'Scheduled'), 31: ('Year-end break', 'Scheduled')}),
      );

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Company totals: sample rows sit on top of the historical counts.
    int count(String s) => state.leaves.where((l) => l.status == s).length;
    final pending = count('Pending');
    final approved = 47 + count('Approved');
    final rejected = 6 + count('Rejected');

    return PageBody(
      title: 'Leave Management',
      subtitle: 'Requests, balances and holidays.',
      actions: [FilledButton(onPressed: () => _newRequest(state), child: const Text('New leave request'))],
      children: [
        PageTabs(labels: const ['Requests', 'Leave balances', 'Company holidays'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        if (_tab == 0) ...[
          StatGrid([
            StatData('Total requests', '${pending + approved + rejected}', 'This month'),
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
              TableFilter('Type', leaveTypes, (l) => l.type),
              TableFilter('Status', const ['Pending', 'Approved', 'Rejected'], (l) => l.status),
            ],
            columns: [
              Col('Employee', (l) => PersonCell(l.name), flex: 17, sort: (l) => l.name),
              Col('Department', (l) => textCell(l.department), flex: 13, sort: (l) => l.department),
              Col('Leave type', (l) => textCell(l.type), flex: 9, sort: (l) => l.type),
              Col('Start', (l) => textCell(formatDate(l.from)), sort: (l) => l.from),
              Col('End', (l) => textCell(formatDate(l.to)), sort: (l) => l.to),
              Col('Days', (l) => textCell('${l.days}'), flex: 5, sort: (l) => l.days),
              Col('Requested', (l) => textCell(formatDate(l.requested)), sort: (l) => l.requested),
              Col('Status', (l) => StatusBadge(l.status), flex: 9, sort: (l) => l.status),
              Col(
                'Actions',
                (l) => Wrap(spacing: 4, runSpacing: 4, children: [
                  SmallButton('Details', () => _details(state, l)),
                  if (l.status == 'Pending') ...[
                    SmallButton('Approve', () => decideLeave(context, state, l, 'Approved')),
                    SmallButton('Reject', () => decideLeave(context, state, l, 'Rejected'), danger: true),
                  ],
                ]),
                flex: 20,
              ),
            ],
          ),
          _calendar(),
        ] else if (_tab == 1)
          AppTable<Employee>(
            title: 'Leave balances (days left)',
            rows: state.employees,
            searchText: (e) => e.name,
            columns: [
              Col('Employee', (e) => PersonCell(e.name, subtitle: e.department), flex: 20, sort: (e) => e.name),
              Col('Annual (of 21)', (e) => textCell('${state.balanceOf(e)[0]}')),
              Col('Sick (of 10)', (e) => textCell('${state.balanceOf(e)[1]}')),
              Col('Emergency (of 5)', (e) => textCell('${state.balanceOf(e)[2]}')),
              Col('Unpaid taken', (e) => textCell('0')),
              Col('Actions', (e) => SmallButton('Adjust balance', () => _adjustBalance(state, e)), flex: 13),
            ],
          )
        else
          _calendar(),
      ],
    );
  }
}
