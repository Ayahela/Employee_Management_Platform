import 'package:flutter/material.dart';

import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/leave_request.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class LeaveRequestsPage extends StatelessWidget {
  const LeaveRequestsPage({super.key});

  void _newRequest(BuildContext context, AppState state) {
    final active = state.employees.where((e) => e.status == 'Active').toList();
    formDialog(
      context,
      title: 'New leave request',
      submitLabel: 'Submit request',
      fields: [
        Field('employee', 'Employee', type: FieldType.choice, options: [for (final e in active) e.name], required: true),
        const Field('type', 'Leave type', type: FieldType.choice, options: ['Annual', 'Sick', 'Emergency', 'Unpaid'], required: true),
        const Field('from', 'From date', type: FieldType.date, required: true),
        const Field('to', 'To date', type: FieldType.date, required: true),
        const Field('reason', 'Reason', type: FieldType.multiline),
      ],
      onSubmit: (v) async {
        final employee = active.where((e) => e.name == v['employee']).firstOrNull;
        if (employee == null) {
          toast('Choose an employee');
          return;
        }
        final from = DateTime.tryParse(v['from'] ?? '');
        final to = DateTime.tryParse(v['to'] ?? '');
        if (from == null || to == null) {
          toast('Pick valid from and to dates');
          return;
        }
        final error = await state.submitLeave(employee, v['type']!, from, to, v['reason'] ?? '');
        toast(error ?? 'Leave request submitted');
      },
    );
  }

  void _decide(BuildContext context, AppState state, LeaveRequest l, String status) {
    final impact = state.leaveImpact(l);
    confirmDialog(
      context,
      title: '$status leave request?',
      message: impact.isEmpty ? 'This updates the request in Turso.' : impact,
      confirmLabel: status,
      onConfirm: () async {
        final error = await state.reviewLeave(l, status);
        toast(error ?? 'Leave request $status');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rows = state.leaves;
    return PageBody(
      title: 'Leave requests',
      subtitle: 'Annual, sick, emergency and unpaid full-day leave requests.',
      actions: [
        FilledButton(
          onPressed: () => _newRequest(context, state),
          child: const Text('New leave request'),
        ),
      ],
      children: [
        StatGrid([
          StatData('Total requests', '${rows.length}', 'From Turso'),
          StatData('Pending', '${rows.where((r) => r.status == 'Pending').length}', 'Awaiting decision'),
          StatData('Approved', '${rows.where((r) => r.status == 'Approved').length}', 'Approved requests'),
          StatData('Rejected', '${rows.where((r) => r.status == 'Rejected').length}', 'Rejected requests'),
        ]),
        AppCard(
          title: 'Leave requests',
          child: rows.isEmpty
              ? const EmptyState(
                  title: 'No leave requests',
                  message: 'No full-day leave requests are stored in Turso yet.',
                )
              : Column(
                  children: [
                    for (final l in rows)
                      ListRow(
                        title: '${l.name} · ${l.type} (${l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays)}d)',
                        subtitle: '${formatDate(l.from)} → ${formatDate(l.to)}${l.reason.isEmpty ? '' : ' · ${l.reason}'}',
                        badge: l.status,
                        actions: [
                          if (l.status == 'Pending') ...[
                            SmallButton('Approve', () => _decide(context, state, l, 'Approved')),
                            SmallButton('Reject', () => _decide(context, state, l, 'Rejected'), danger: true),
                          ],
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
