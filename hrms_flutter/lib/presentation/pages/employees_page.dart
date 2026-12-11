import 'package:flutter/material.dart';

import '../extensions/employee_photo_x.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/department.dart';
import '../layout/app_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

class EmployeesPage extends StatefulWidget {
  const EmployeesPage({super.key, this.initialQuery = '', this.initialName = ''});
  final String initialQuery;
  final String initialName;

  @override
  State<EmployeesPage> createState() => _EmployeesPageState();
}

class _EmployeesPageState extends State<EmployeesPage> {
  bool _openedPrefilledForm = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_openedPrefilledForm && widget.initialName.trim().isNotEmpty) {
      _openedPrefilledForm = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          employeeForm(context, AppScope.of(context), null, widget.initialName);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final total = state.employees.length;
    final active = state.employees.where((e) => e.status == 'Active').length;
    final inactive = state.employees.where((e) => e.status == 'Inactive').length;
    final now = DateTime.now();
    final newThisMonth = state.employees.where((e) => e.hired.year == now.year && e.hired.month == now.month).length;
    final pct = total == 0 ? 0 : (active * 100 / total).round();
    return PageBody(
      title: 'Employees',
      subtitle: 'Manage the employee directory and profiles.',
      actions: [

        FilledButton.icon(onPressed: () => employeeForm(context, state), icon: const Icon(Icons.add, size: 18), label: const Text('Add employee')),
      ],
      children: [
        if (state.loadError != null)
          AppCard(child: Text('Could not load data: ${state.loadError}', style: const TextStyle(color: AppColors.danger))),
        StatGrid([
          StatData('Total employees', '$total', 'Across ${state.departments.length} departments'),
          StatData('Active', '$active', '$pct% of headcount', AppColors.success),
          StatData('Inactive', '$inactive', 'Suspended or left'),
          StatData('New this month', '$newThisMonth', 'Hired in ${now.month}/${now.year}', AppColors.secondary),
        ]),
        AppTable<Employee>(
          title: 'Employee directory',
          rows: state.employees,
          initialQuery: widget.initialQuery,
          minWidth: 1150,
          searchText: (e) => '${e.name} ${e.email} ${e.id}',
          filters: [
            TableFilter('Department', state.departmentNames, (e) => e.department),
            TableFilter('Status', const ['Active', 'Inactive'], (e) => e.status),
          ],
          columns: [
            Col('Employee', (e) => PersonCell(e.name, subtitle: e.email, image: e.photo), flex: 22, sort: (e) => e.name),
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
                      message: '${e.name} will be removed from the directory. You can undo it right after.',
                      confirmLabel: 'Delete',
                      danger: true, onConfirm: () {
                    deleteWithUndo<Employee>(
                      onUpdate: state.update,
                      rows: state.employees,
                      row: e,
                      message: '${e.name} deleted',
                      restoredMessage: '${e.name} restored',
                      afterChange: state.recount,
                      commit: () => state.deleteEmployee(e),
                    );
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
