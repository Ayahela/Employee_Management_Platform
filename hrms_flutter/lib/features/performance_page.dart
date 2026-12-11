import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';
import 'actions.dart';

class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key});

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final annual = _tab == 1;
    double score(Employee e) => state.scores[e.id] ?? 0;
    String status(Employee e) => score(e) == 0 ? 'Pending' : (score(e) < 3 ? 'Needs improvement' : 'Completed');

    return PageBody(
      title: 'Performance',
      subtitle: 'Evaluations, goals and development plans.',
      actions: [
        OutlinedButton(onPressed: () => evaluationForm(context, state), child: const Text('Set goals')),
        FilledButton(onPressed: () => evaluationForm(context, state), child: const Text('Create evaluation')),
      ],
      children: [
        PageTabs(labels: const ['Monthly', 'Annual', 'History & goals'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        if (_tab < 2) ...[
          StatGrid([
            StatData('Average score', annual ? '3.9 / 5' : '4.0 / 5', annual ? 'Annual 2026' : 'November', AppColors.secondary),
            const StatData('Top performers', '32', 'Score 4.5 or higher', AppColors.success),
            const StatData('Need improvement', '14', 'Score below 3.0', AppColors.danger),
            StatData('Completed evaluations', annual ? '96' : '188', 'of 236 active', AppColors.success),
            StatData('Pending evaluations', annual ? '140' : '48', 'Due 10 December', AppColors.warning),
          ]),
          AppTable<Employee>(
            key: ValueKey(_tab),
            title: '${annual ? 'Annual' : 'Monthly'} evaluations',
            rows: state.employees,
            minWidth: 1150,
            searchText: (e) => e.name,
            filters: [
              TableFilter('Department', state.departmentNames, (e) => e.department),
              TableFilter('Status', const ['Completed', 'Pending', 'Needs improvement'], status),
            ],
            columns: [
              Col('Employee', (e) => PersonCell(e.name), flex: 17, sort: (e) => e.name),
              Col('Department', (e) => textCell(e.department), flex: 12, sort: (e) => e.department),
              Col('Job position', (e) => textCell(e.position), flex: 16),
              Col('Score', (e) => textCell(score(e) == 0 ? '-' : score(e).toStringAsFixed(1)), flex: 6, sort: score),
              Col('Last evaluation', (e) => textCell(annual ? '15 Dec 2025' : '28 Oct 2026')),
              Col('Status', (e) => StatusBadge(status(e)), flex: 11, sort: status),
              Col(
                'Actions',
                (e) => Wrap(spacing: 4, runSpacing: 4, children: [
                  SmallButton('Evaluate', () => evaluationForm(context, state, e)),
                  SmallButton('History', () => setState(() => _tab = 2)),
                ]),
                flex: 15,
              ),
            ],
          ),
          Columns(children: const [
            AppCard(
              title: 'Top performers',
              child: Column(children: [
                ListRow(title: 'Chloe Martin', subtitle: 'Score 4.7 / 5', badge: 'On track'),
                ListRow(title: 'Mariam Adel', subtitle: 'Score 4.6 / 5', badge: 'On track'),
              ]),
            ),
            AppCard(
              title: 'Improvement plans',
              child: Column(children: [
                ListRow(title: 'Ahmed Samir', subtitle: 'Response time target · review 15 Jan', badge: 'In progress'),
                ListRow(title: 'Marco Rossi', subtitle: 'Delivery accuracy · on hold', badge: 'Pending'),
              ]),
            ),
          ]),
        ] else ...[
          const AppCard(
            title: 'Performance history: company average',
            child: LineChart([('2022', 3.5), ('2023', 3.7), ('2024', 3.8), ('2025', 3.9), ('2026', 4.0)], min: 3, max: 5),
          ),
          const AppCard(
            title: 'Goals and manager feedback',
            child: Column(children: [
              ListRow(title: 'Mariam Adel: ship the offline attendance module', subtitle: '"Strong ownership and clear communication." Omar Farouk', badge: 'On track'),
              ListRow(title: 'Daniel Okafor: close 12 enterprise renewals', subtitle: '"Great pipeline discipline, tighten forecasting." Sofia Marquez', badge: 'In progress'),
            ]),
          ),
        ],
      ],
    );
  }
}
