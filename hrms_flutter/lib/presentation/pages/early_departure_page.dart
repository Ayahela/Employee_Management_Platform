import 'package:flutter/material.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class EarlyDeparturePage extends StatelessWidget {
  const EarlyDeparturePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final rows = state.earlyDepartureRequests;
    return PageBody(
      title: 'Early Departure',
      subtitle: 'Review employee requests to leave before the end of the workday.',
      actions: [
        OutlinedButton.icon(
          onPressed: state.loading ? null : state.load,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
      ],
      children: [
        StatGrid([
          StatData('Total requests', '${rows.length}', 'From Turso'),
          StatData('Pending', '${rows.where((r) => '${r['status']}' == 'Pending').length}', 'Awaiting decision'),
          StatData('Approved', '${rows.where((r) => '${r['status']}' == 'Approved').length}', 'Approved requests'),
          StatData('Rejected', '${rows.where((r) => '${r['status']}' == 'Rejected').length}', 'Rejected requests'),
        ]),
        AppCard(
          title: 'Early-departure requests',
          child: rows.isEmpty
              ? const EmptyState(
                  title: 'No requests',
                  message: 'No early-departure permissions are stored in Turso yet.',
                )
              : Column(
                  children: [
                    for (final r in rows)
                      ListRow(
                        title: state.employees
                                .where((e) => e.dbId == '${r['employee_id']}' || e.id == '${r['employee_id']}')
                                .firstOrNull
                                ?.name ??
                            'Employee ${r['employee_id']}',
                        subtitle: '${r['request_date']} · ${r['departure_time']} · ${r['reason'] ?? ''}',
                        badge: '${r['status']}',
                        actions: [
                          if ('${r['status']}' == 'Pending') ...[
                            SmallButton('Approve', () => _decide(context, state, r, 'Approved')),
                            SmallButton('Reject', () => _decide(context, state, r, 'Rejected'), danger: true),
                          ],
                        ],
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  void _decide(BuildContext context, AppState state, Map<String, dynamic> row, String status) {
    confirmDialog(
      context,
      title: '$status request?',
      message: 'This updates the request in Turso.',
      confirmLabel: status,
      onConfirm: () async {
        final error = await state.reviewEarlyDeparture('${row['id']}', status);
        toast(error ?? 'Request $status');
      },
    );
  }
}
