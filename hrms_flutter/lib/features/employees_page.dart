import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../layout/app_page.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'actions.dart';

class EmployeesPage extends StatelessWidget {
  const EmployeesPage({super.key, this.initialQuery = ''});
  final String initialQuery;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    // Company totals include employees that are not in the sample rows.
    final extra = state.employees.length - 12;
    return PageBody(
      title: 'Employees',
      subtitle: 'Manage the employee directory and profiles.',
      actions: [
        OutlinedButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export')),
        FilledButton.icon(onPressed: () => employeeForm(context, state), icon: const Icon(Icons.add, size: 18), label: const Text('Add employee')),
      ],
      children: [
        StatGrid([
          StatData('Total employees', '${248 + extra}', 'Across 8 departments'),
          StatData('Active', '${236 + extra}', '95% of headcount', AppColors.success),
          const StatData('Inactive', '12', 'Suspended or left'),
          const StatData('New this month', '7', '+3 vs October', AppColors.secondary),
        ]),
        AppTable<Employee>(
          title: 'Employee directory',
          rows: state.employees,
          initialQuery: initialQuery,
          minWidth: 1150,
          searchText: (e) => '${e.name} ${e.email} ${e.id}',
          filters: [
            TableFilter('Department', state.departmentNames, (e) => e.department),
            TableFilter('Status', const ['Active', 'Inactive'], (e) => e.status),
          ],
          columns: [
            Col('Employee', (e) => PersonCell(e.name, subtitle: e.email), flex: 22, sort: (e) => e.name),
            Col('Employee ID', (e) => textCell(e.id), sort: (e) => e.id),
            Col('Department', (e) => textCell(e.department), flex: 13, sort: (e) => e.department),
            Col('Job position', (e) => textCell(e.position), flex: 16, sort: (e) => e.position),
            Col('Employed', (e) => textCell(formatDate(e.hired)), sort: (e) => e.hired),
            Col('Status', (e) => StatusBadge(e.status), flex: 8, sort: (e) => e.status),
            Col(
              'Actions',
              (e) => Wrap(spacing: 4, runSpacing: 4, children: [
                SmallButton('View', () => goTo(context, '${AppPage.profile.route}?id=${e.id}')),
                SmallButton('Edit', () => employeeForm(context, state, e)),
                SmallButton(
                  'Delete',
                  () => confirmDialog(context,
                      title: 'Delete employee?',
                      message: '${e.name} will be removed from the directory. This cannot be undone.',
                      confirmLabel: 'Delete',
                      danger: true, onConfirm: () {
                    state.update(() => state.employees.remove(e));
                    toast('Employee deleted');
                  }),
                  danger: true,
                ),
              ]),
              flex: 17,
            ),
          ],
        ),
      ],
    );
  }
}
