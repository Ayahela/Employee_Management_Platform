import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../layout/app_page.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'actions.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final pending = state.leaves.where((l) => l.status == 'Pending').toList();

    Widget people(String title, List<(String, String)> items, {String? badge, String? action, void Function(String name)? onAction}) => AppCard(
          title: title,
          child: Column(children: [
            for (final (name, sub) in items)
              ListRow(title: name, subtitle: sub, badge: badge, actions: [if (action != null) SmallButton(action, () => onAction?.call(name))]),
          ]),
        );

    return PageBody(
      title: 'Dashboard',
      subtitle: 'Thursday, 26 November 2026. Here is what needs your attention.',
      actions: [
        OutlinedButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export summary')),
        FilledButton(onPressed: () => employeeForm(context, state), child: const Text('Add employee')),
      ],
      children: [
        StatGrid([
          const StatData('Total employees', '248', '+7 this month', AppColors.success),
          const StatData('Present today', '214', '90.7% of active staff', AppColors.success),
          const StatData('Absent today', '9', '3 without notice', AppColors.danger),
          const StatData('On leave', '13', 'Approved leave', AppColors.secondary),
          StatData('Pending leave requests', '${pending.length}', 'Awaiting approval', AppColors.warning),
          StatData('Total departments', '${state.departments.length}', '${state.departments.length} managers'),
        ]),
        AppCard(
          title: 'Quick actions',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: () => employeeForm(context, state), child: const Text('Add employee')),
            OutlinedButton(onPressed: () => goTo(context, AppPage.leave.route), child: const Text('Review leave requests')),
            OutlinedButton(onPressed: () => goTo(context, AppPage.payroll.route), child: const Text('Run payroll')),
            OutlinedButton(onPressed: () => announcementForm(context, state), child: const Text('Post announcement')),
            OutlinedButton(onPressed: () => uploadForm(context, state), child: const Text('Upload document')),
            OutlinedButton(onPressed: () => vacancyForm(context, state), child: const Text('New vacancy')),
          ]),
        ),
        Columns(minWidth: 380, flex: const [3, 2], children: [
          const AppCard(
            title: 'Monthly attendance trend',
            note: 'Average rate',
            child: LineChart([('Jun', 92), ('Jul', 89), ('Aug', 87), ('Sep', 93), ('Oct', 94), ('Nov', 91)], min: 80, max: 100, suffix: '%'),
          ),
          AppCard(
            title: 'Employees by department',
            child: DonutChart([for (final d in state.departments) (d.name, d.count.toDouble())], unit: 'employees'),
          ),
        ]),
        Columns(children: [
          const AppCard(
            title: 'Employee growth',
            note: 'Headcount',
            child: BarChart([('Jun', 221), ('Jul', 226), ('Aug', 230), ('Sep', 237), ('Oct', 241), ('Nov', 248)]),
          ),
          const AppCard(
            title: 'Leave statistics',
            note: 'Requests this month',
            child: BarChart([('Annual', 34), ('Sick', 18), ('Emergency', 8), ('Unpaid', 4)], color: AppColors.primary),
          ),
          AppCard(
            title: 'Pending approvals',
            child: pending.isEmpty
                ? const EmptyState(title: "You're all caught up", message: 'No requests are waiting.')
                : Column(children: [
                    for (final l in pending.take(3))
                      ListRow(title: l.name, subtitle: '${l.type}, ${formatDate(l.from)} (${l.days} d)', actions: [
                        SmallButton('Approve', () => decideLeave(context, state, l, 'Approved')),
                        SmallButton('Reject', () => decideLeave(context, state, l, 'Rejected'), danger: true),
                      ]),
                  ]),
          ),
        ]),
        Columns(children: [
          people('Recent activities', const [
            ('Farah Zaki', 'Generated November payroll draft · 20 min ago'),
            ('Omar Farouk', 'Approved leave for Liam Carter · 1 h ago'),
            ('Rana Sherif', 'Moved Hassan Ali to Interview · 3 h ago'),
          ]),
          people('Upcoming birthdays', const [('Priya Nair', '28 November'), ('Ahmed Samir', '3 December'), ('Chloe Martin', '9 December')],
              action: 'Send wishes', onAction: (n) => toast('Greeting sent to $n')),
          people('Contract expirations', const [('Daniel Okafor', '8 Dec 2026 · 12 days left'), ('Rana Sherif', '15 Dec 2026 · 19 days left')],
              badge: 'Expiring', action: 'View', onAction: (_) => goTo(context, AppPage.documents.route)),
        ]),
        people('Recent employee additions', const [('Youssef Gamal', 'Product Designer · 9 Nov'), ('Hana Suzuki', 'Sales Representative · 2 Nov')],
            action: 'Profile', onAction: (name) {
          final match = state.employees.where((e) => e.name == name);
          if (match.isNotEmpty) goTo(context, '${AppPage.profile.route}?id=${match.first.id}');
        }),
      ],
    );
  }
}
