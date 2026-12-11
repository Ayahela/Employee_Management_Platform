import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';

class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return PageBody(
      title: 'Reports & Analytics',
      subtitle: 'Workforce trends for 2026.',
      actions: [
        OutlinedButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export PDF')),
        FilledButton(onPressed: () => toast('Export is not connected yet'), child: const Text('Export CSV')),
      ],
      children: [
        const StatGrid([
          StatData('Headcount growth', '+12.2%', 'Since June', AppColors.success),
          StatData('Turnover rate', '6.4%', 'Rolling 12 months', AppColors.warning),
          StatData('Average attendance', '91%', 'Last 6 months', AppColors.success),
          StatData('Time to hire', '27 days', 'Average', AppColors.secondary),
        ]),
        const Columns(minWidth: 400, children: [
          AppCard(
            title: 'Headcount',
            child: LineChart([('Jun', 221), ('Jul', 226), ('Aug', 230), ('Sep', 237), ('Oct', 241), ('Nov', 248)], min: 200, max: 260),
          ),
          AppCard(
            title: 'Payroll cost',
            note: 'USD millions',
            child: BarChart([('Jun', 1.05), ('Jul', 1.08), ('Aug', 1.10), ('Sep', 1.14), ('Oct', 1.16), ('Nov', 1.18)], color: AppColors.primary, suffix: 'M'),
          ),
        ]),
        Columns(children: [
          AppCard(
            title: 'Candidates by stage',
            child: DonutChart([for (final s in AppConstants.recruitmentStages) (s, state.candidates.where((c) => c.stage == s).length.toDouble())], unit: 'candidates'),
          ),
          AppCard(
            title: 'Saved reports',
            child: Column(children: [
              for (final (name, frequency) in const [('Attendance summary', 'Daily'), ('Payroll register', 'Monthly'), ('Leave balances', 'Weekly'), ('Headcount and turnover', 'Quarterly')])
                ListRow(title: name, subtitle: frequency, actions: [SmallButton('Run', () => toast('Report generation is not connected yet'))]),
            ]),
          ),
        ]),
      ],
    );
  }
}
