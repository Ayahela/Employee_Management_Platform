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

class PayrollPage extends StatefulWidget {
  const PayrollPage({super.key});

  @override
  State<PayrollPage> createState() => _PayrollPageState();
}

class _PayrollPageState extends State<PayrollPage> {
  static const _months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  int _month = DateTime.now().month - 1;

  void _addSalary(AppState state) {
    formDialog(
      context,
      title: 'Add salary',
      fields: [
        Field('who', 'Employee', type: FieldType.choice, options: [for (final e in state.employees) e.name], required: true),
        const Field('amount', 'Basic salary', type: FieldType.number, required: true),
      ],
      validate: (v) => (double.tryParse(v['amount']!) ?? -1) < 0 ? 'Enter a positive number.' : null,
      onSubmit: (v) async {
        final e=state.employees.firstWhere((x)=>x.name==v['who']);
        final error=await state.savePayroll(e,basic:double.parse(v['amount']!));
        toast(error ?? 'Salary saved to Turso for ${e.name}');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final awaiting = state.employees.any((e) => e.payStatus == 'Pending');

    return PageBody(
      title: 'Payroll & Salaries',
      subtitle: '${_months[_month]} ${DateTime.now().year} payroll run',
      actions: [
        DropdownButton<int>(
          value: _month,
          items: [for (var i = 0; i < _months.length; i++) DropdownMenuItem(value: i, child: Text('${_months[i]} ${DateTime.now().year}'))],
          onChanged: (v) => setState(() => _month = v ?? _month),
        ),
        OutlinedButton(onPressed: () => _addSalary(state), child: const Text('Add salary')),
        OutlinedButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export report')),
        FilledButton(
          onPressed: awaiting
              ? () => confirmDialog(context, title: 'Pay all pending salaries?', message: 'Pending employees will be marked as paid.', confirmLabel: 'Confirm payment', onConfirm: () {
                    state.setPayrollPaid().then((error)=>toast(error ?? 'Payroll marked as paid in Turso'));
                  })
              : null,
          child: const Text('Mark all paid'),
        ),
      ],
      children: [
        StatGrid([
          StatData('Total monthly payroll', money(state.employees.fold<double>(0, (sum, e) => sum + e.basic + e.bonus + e.overtime - e.deductions)), '${state.employees.length} employees'),
          StatData('Total bonuses', money(state.employees.fold<double>(0, (sum, e) => sum + e.bonus)), 'Loaded employee data', AppColors.success),
          StatData('Total deductions', money(state.employees.fold<double>(0, (sum, e) => sum + e.deductions)), 'Loaded employee data', AppColors.danger),
          StatData('Awaiting payment', '${state.employees.where((e) => e.payStatus == 'Pending').length}', 'Employees', AppColors.warning),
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
            Col('Employee', (e) => PersonCell(e.name, subtitle: e.position, image: e.photo), flex: 18, sort: (e) => e.name),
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
