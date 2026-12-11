import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/employee.dart';
import '../forms/hr_forms.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class DailyPermissionsPage extends StatelessWidget {
  const DailyPermissionsPage({super.key});

  String _employeeLabel(Employee employee) => '${employee.name} (${employee.id})';

  void _submitRequest(BuildContext context, AppState state) {
    final activeEmployees = state.employees.where((e) => e.status == 'Active' && e.dbId != null && e.role.trim().toLowerCase() == 'employee').toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (activeEmployees.isEmpty) {
      toast('There are no active employees available. Add or activate an employee first.');
      return;
    }
    final labels = activeEmployees.map(_employeeLabel).toList();
    formDialog(
      context,
      title: 'Submit a daily permission',
      subtitle: 'Select the employee, requested departure time, and reason. The request is automatically recorded for today; no date needs to be selected.',
      submitLabel: 'Send request to HR',
      fields: [
        Field(
          'employee',
          'Employee',
          type: FieldType.select,
          options: labels,
          required: true,
          initial: labels.first,
        ),
        const Field('time', 'Requested departure time', type: FieldType.time, initial: '15:00', required: true),
        const Field('reason', 'Reason', type: FieldType.multiline, required: true),
      ],
      validate: (values) {
        final time = values['time'] ?? '';
        if (!RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(time)) return 'Choose a valid departure time.';
        if ((values['reason'] ?? '').trim().isEmpty) return 'Enter a reason for leaving early.';
        return null;
      },
      onSubmit: (values) async {
        final label = values['employee']!;
        final employee = activeEmployees.firstWhere((e) => _employeeLabel(e) == label);
        final error = await state.submitDailyPermission(
          employee,
          values['time']!,
          values['reason']!,
        );
        toast(error ?? 'Daily permission request sent to HR for ${employee.name}.');
      },
    );
  }

  void _review(BuildContext context, AppState state, Map<String, dynamic> request, String status) {
    final employee = '${request['employee_name'] ?? 'Employee'}';
    final time = '${request['departure_time'] ?? ''}';
    confirmDialog(
      context,
      title: status == 'Approved' ? 'Approve daily permission?' : 'Reject daily permission?',
      message: '$employee requested permission to leave early today at $time. ${status == 'Approved' ? 'Approve this request?' : 'Reject this request?'}',
      confirmLabel: status == 'Approved' ? 'Approve' : 'Reject',
      danger: status == 'Rejected',
      onConfirm: () async {
        final error = await state.reviewDailyPermission('${request['id']}', status);
        toast(error ?? 'Daily permission ${status.toLowerCase()}.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pending = state.dailyPermissionRequests.where((r) => '${r['status']}'.toLowerCase() == 'pending').length;
    final approved = state.dailyPermissionRequests.where((r) => '${r['status']}'.toLowerCase() == 'approved').length;
    final rejected = state.dailyPermissionRequests.where((r) => '${r['status']}'.toLowerCase() == 'rejected').length;

    return PageBody(
      title: 'Daily Permissions',
      subtitle: 'Daily permission requests with submission timestamps and HR actions.',
      actions: [
        OutlinedButton.icon(
          onPressed: state.loading ? null : state.load,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
        FilledButton.icon(
          onPressed: () => _submitRequest(context, state),
          icon: const Icon(Icons.add_alarm, size: 18),
          label: const Text('New daily permission'),
        ),
      ],
      children: [
        AppCard(
          title: 'Submitting a daily permission',
          note: 'Request flow',
          child: const Text(
            'This HR screen lets HR record a daily permission request for an employee. Select the employee, choose a departure time later than the current time (for example 3:00 PM), and enter the reason. Today is recorded automatically; active HR users receive a notification.',
          ),
        ),
        StatGrid([
          StatData('Total requests', '${state.dailyPermissionRequests.length}', 'Daily requests retained for the current month'),
          StatData('Pending', '$pending', 'Waiting for HR', AppColors.warning),
          StatData('Approved', '$approved', 'Approved requests', AppColors.success),
          StatData('Rejected', '$rejected', 'Rejected requests', AppColors.danger),
        ]),
        AppTable<Map<String, dynamic>>(
          title: 'Daily permission requests for today and this month',
          note: 'Submission date and time are shown for each request. Requests from previous months are cleaned up automatically.',
          rows: state.dailyPermissionRequests,
          minWidth: 1180,
          searchText: (r) => '${r['employee_name'] ?? ''} ${r['employee_id'] ?? ''} ${r['reason'] ?? ''}',
          filters: [
            TableFilter('Status', const ['Pending', 'Approved', 'Rejected'], (r) => '${r['status'] ?? 'Pending'}'),
          ],
          columns: [
            Col('Employee', (r) => textCell('${r['employee_name'] ?? 'Unknown employee'}'), flex: 16, sort: (r) => '${r['employee_name'] ?? ''}'),
            Col('Department', (r) => textCell('${r['department_name'] ?? '-'}'), flex: 12),
            Col('Submitted at', (r) => textCell('${r['created_at'] ?? r['request_date'] ?? '-'}'), flex: 15, sort: (r) => '${r['created_at'] ?? r['request_date'] ?? ''}'),
            Col('Departure time', (r) => textCell('${r['departure_time'] ?? '-'}'), flex: 9, sort: (r) => '${r['departure_time'] ?? ''}'),
            Col('Reason', (r) => Text('${r['reason'] ?? '-'}', maxLines: 2, overflow: TextOverflow.ellipsis), flex: 20),
            Col('Status', (r) => StatusBadge('${r['status'] ?? 'Pending'}'), flex: 9, sort: (r) => '${r['status'] ?? ''}'),
            Col(
              'Actions',
              (r) => Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  if ('${r['status'] ?? 'Pending'}'.toLowerCase() == 'pending') ...[
                    SmallButton('Accept', () => _review(context, state, r, 'Approved')),
                    SmallButton('Deny', () => _review(context, state, r, 'Rejected'), danger: true),
                  ],
                  SmallButton('Delete', () => confirmDialog(context, title: 'Delete daily permission?', message: 'This request will be permanently deleted.', confirmLabel: 'Delete', danger: true, onConfirm: () async { final error = await state.deleteDailyPermission('${r['id']}'); toast(error ?? 'Daily permission deleted.'); }), danger: true),
                ],
              ),
              flex: 17,
            ),
          ],
        ),
      ],
    );
  }
}
