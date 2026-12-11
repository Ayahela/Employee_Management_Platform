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

class PayrollPage extends StatefulWidget {
  const PayrollPage({super.key});

  @override
  State<PayrollPage> createState() => _PayrollPageState();
}

class _PayrollPageState extends State<PayrollPage> {
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November'];
  int _month = 10;

  void _addSalary(AppState state) {
    formDialog(
      context,
      title: 'Add salary',
      fields: [
        Field('who', 'Employee', type: FieldType.choice, options: [for (final e in state.employees) e.name], required: true),
        const Field('amount', 'Basic salary', type: FieldType.number, required: true),
      ],
      validate: (v) => (double.tryParse(v['amount']!) ?? -1) < 0 ? 'Enter a positive number.' : null,
      onSubmit: (v) {
        final e = state.employees.firstWhere((x) => x.name == v['who']);
        state.update(() => e.basic = double.parse(v['amount']!));
        toast('Salary saved for ${e.name}');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final awaiting = state.employees.any((e) => e.payStatus == 'Pending');

    return PageBody(
      title: 'Payroll & Salaries',
      subtitle: '${_months[_month]} 2026 payroll run (sample amounts in USD)',
      actions: [
        DropdownButton<int>(
          value: _month,
          items: [for (var i = 0; i < _months.length; i++) DropdownMenuItem(value: i, child: Text('${_months[i]} 2026'))],
          onChanged: (v) => setState(() => _month = v ?? _month),
        ),
        OutlinedButton(onPressed: () => _addSalary(state), child: const Text('Add salary')),
        OutlinedButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export report')),
        FilledButton(
          onPressed: awaiting
              ? () => confirmDialog(context, title: 'Pay all pending salaries?', message: 'Pending employees will be marked as paid.', confirmLabel: 'Confirm payment', onConfirm: () {
                    state.update(() {
                      for (final e in state.employees) {
                        e.payStatus = 'Paid';
                      }
                    });
                    toast('Payroll marked as paid');
                  })
              : null,
          child: const Text('Mark all paid'),
        ),
      ],
      children: [
        StatGrid([
          const StatData('Total monthly payroll', '\$1,184,600', '248 employees'),
          const StatData('Total bonuses', '\$48,200', 'This month', AppColors.success),
          const StatData('Total deductions', '\$62,750', 'Tax, insurance, absence', AppColors.danger),
          StatData('Awaiting payment', awaiting ? '34' : '0', 'Employees', AppColors.warning),
        ]),
        AppTable<Employee>(
          title: 'Payroll',
          note: 'Net = basic + bonus + overtime - deductions',
          rows: state.employees,
          minWidth: 1500,
          searchText: (e) => '${e.name} ${e.id}',
          filters: [
            TableFilter('Department', state.departmentNames, (e) => e.department),
            TableFilter('Status', const ['Paid', 'Pending'], (e) => e.payStatus),
          ],
          columns: [
            Col('Employee', (e) => PersonCell(e.name, subtitle: e.position), flex: 18, sort: (e) => e.name),
            Col('Employee ID', (e) => textCell(e.id), sort: (e) => e.id),
            Col('Department', (e) => textCell(e.department), flex: 12, sort: (e) => e.department),
            Col('Basic', (e) => textCell(money(e.basic)), flex: 7, sort: (e) => e.basic),
            Col('Bonus', (e) => textCell(money(e.bonus)), flex: 6, sort: (e) => e.bonus),
            Col('Deductions', (e) => textCell(money(e.deductions)), flex: 8, sort: (e) => e.deductions),
            Col('Overtime', (e) => textCell(money(e.overtime)), flex: 7, sort: (e) => e.overtime),
            Col('Net salary', (e) => Text(money(e.net), style: const TextStyle(fontWeight: FontWeight.w700)), flex: 8, sort: (e) => e.net),
            Col('Status', (e) => StatusBadge(e.payStatus), flex: 7, sort: (e) => e.payStatus),
            Col(
              'Actions',
              (e) => Wrap(spacing: 4, runSpacing: 4, children: [
                SmallButton('Edit', () => salaryForm(context, state, e, SalaryChange.salary)),
                SmallButton('+ Bonus', () => salaryForm(context, state, e, SalaryChange.bonus)),
                SmallButton('+ Deduct', () => salaryForm(context, state, e, SalaryChange.deduction)),
                SmallButton('Payslip', () => payslipDialog(context, e)),
                SmallButton('History', () => goTo(context, '${AppPage.profile.route}?id=${e.id}&tab=4')),
              ]),
              flex: 26,
            ),
          ],
        ),
      ],
    );
  }
}
