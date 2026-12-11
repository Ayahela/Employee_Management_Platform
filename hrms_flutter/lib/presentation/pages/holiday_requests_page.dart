import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/leave_request.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class HolidayRequestsPage extends StatelessWidget {
  const HolidayRequestsPage({super.key});

  void _review(BuildContext context, AppState state, LeaveRequest request, String status) {
    confirmDialog(
      context,
      title: status == 'Approved' ? 'Accept leave request?' : 'Reject leave request?',
      message: '${request.name} requested ${request.type} leave from ${formatDate(request.from)} to ${formatDate(request.to)}. ${status == 'Approved' ? 'Accept' : 'Reject'} this request?',
      confirmLabel: status == 'Approved' ? 'Accept' : 'Reject',
      danger: status == 'Rejected',
      onConfirm: () async {
        final error = await state.reviewLeave(request, status);
        toast(error ?? 'Leave request ${status == 'Approved' ? 'accepted' : 'rejected'}.');
      },
    );
  }

  void _delete(BuildContext context, AppState state, LeaveRequest request) {
    confirmDialog(
      context,
      title: 'Delete leave request?',
      message: 'The request from ${request.name} (${formatDate(request.from)} – ${formatDate(request.to)}) will be permanently deleted.',
      confirmLabel: 'Delete',
      danger: true,
      onConfirm: () async {
        final error = await state.deleteLeaveRequest(request);
        toast(error ?? 'Leave request deleted.');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pending = state.leaves.where((r) => r.status == 'Pending').length;
    final accepted = state.leaves.where((r) => r.status == 'Approved').length;
    final rejected = state.leaves.where((r) => r.status == 'Rejected').length;

    return PageBody(
      title: 'Holiday Requests',
      subtitle: 'Review employee leave requests submitted with date ranges. Accept, reject, or delete each request.',
      actions: [
        OutlinedButton.icon(
          onPressed: state.loading ? null : state.load,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
      ],
      children: [
        if (state.leaveError != null)
          AppCard(
            child: Text(
              'Leave requests could not be loaded: ${state.leaveError}',
              style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
            ),
          ),
        StatGrid([
          StatData('Total requests', '${state.leaves.length}', 'All employee requests'),
          StatData('Pending', '$pending', 'Waiting for HR', AppColors.warning),
          StatData('Accepted', '$accepted', 'Approved requests', AppColors.success),
          StatData('Rejected', '$rejected', 'Rejected requests', AppColors.danger),
        ]),
        AppTable<LeaveRequest>(
          title: 'Employee holiday requests',
          note: 'Requests include the requested date range, leave type, reason, and current decision.',
          rows: state.leaves,
          minWidth: 1240,
          searchText: (r) => '${r.name} ${r.department} ${r.type} ${r.reason}',
          filters: [
            TableFilter('Status', const ['Pending', 'Approved', 'Rejected'], (r) => r.status),
            TableFilter('Leave type', state.leaves.map((r) => r.type).toSet().toList()..sort(), (r) => r.type),
          ],
          columns: [
            Col('Employee', (r) => textCell(r.name), flex: 14, sort: (r) => r.name),
            Col('Department', (r) => textCell(r.department.isEmpty ? '-' : r.department), flex: 11),
            Col('Leave type', (r) => textCell(r.type), flex: 9),
            Col('From', (r) => textCell(formatDate(r.from)), flex: 9, sort: (r) => r.from),
            Col('To', (r) => textCell(formatDate(r.to)), flex: 9, sort: (r) => r.to),
            Col('Days', (r) => textCell('${r.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays)}'), flex: 5),
            Col('Reason', (r) => Text(r.reason, maxLines: 2, overflow: TextOverflow.ellipsis), flex: 17),
            Col('Status', (r) => StatusBadge(r.status), flex: 8, sort: (r) => r.status),
            Col(
              'Actions',
              (r) => Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  if (r.status == 'Pending') ...[
                    SmallButton('Accept', () => _review(context, state, r, 'Approved')),
                    SmallButton('Reject', () => _review(context, state, r, 'Rejected'), danger: true),
                  ],
                  SmallButton('Delete', () => _delete(context, state, r), danger: true),
                ],
              ),
              flex: 16,
            ),
          ],
        ),
      ],
    );
  }
}
