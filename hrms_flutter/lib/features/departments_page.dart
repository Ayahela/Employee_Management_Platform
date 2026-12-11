import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/app_table.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';

class DepartmentsPage extends StatefulWidget {
  const DepartmentsPage({super.key});

  @override
  State<DepartmentsPage> createState() => _DepartmentsPageState();
}

class _DepartmentsPageState extends State<DepartmentsPage> {
  int _tab = 0;

  void _form(AppState state, [Department? d]) {
    formDialog(
      context,
      title: d == null ? 'Create department' : 'Edit department',
      fields: [
        Field('name', 'Department name', required: true, initial: d?.name ?? ''),
        Field('manager', 'Department manager', required: true, initial: d?.manager ?? ''),
        Field('description', 'Description', type: FieldType.multiline, initial: d?.description ?? ''),
      ],
      onSubmit: (v) {
        state.update(() {
          final target = d ?? Department('', '', 0, '', []);
          target
            ..name = v['name']!
            ..manager = v['manager']!
            ..description = v['description']!;
          if (d == null) state.departments.add(target);
        });
        toast('Department saved');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final total = state.departments.fold<int>(0, (a, d) => a + d.count);
    return PageBody(
      title: 'Departments',
      subtitle: 'Structure, managers and reporting lines.',
      actions: [FilledButton(onPressed: () => _form(state), child: const Text('Create department'))],
      children: [
        PageTabs(labels: const ['Departments', 'Organization chart'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        if (_tab == 0) ...[
          StatGrid([
            StatData('Total departments', '${state.departments.length}', 'All active'),
            StatData('Total managers', '${state.departments.length}', 'One per department', AppColors.secondary),
            StatData('Total employees', '$total', 'Across all teams'),
          ]),
          AppTable<Department>(
            title: 'All departments',
            rows: state.departments,
            searchText: (d) => '${d.name} ${d.manager}',
            columns: [
              Col('Department', (d) => textCell(d.name), flex: 13, sort: (d) => d.name),
              Col('Manager', (d) => PersonCell(d.manager), flex: 15, sort: (d) => d.manager),
              Col('Employees', (d) => textCell('${d.count}'), flex: 8, sort: (d) => d.count),
              Col('Description', (d) => Text(d.description, maxLines: 2, overflow: TextOverflow.ellipsis), flex: 24),
              Col(
                'Actions',
                (d) => Wrap(spacing: 4, runSpacing: 4, children: [
                  SmallButton('Edit', () => _form(state, d)),
                  SmallButton(
                    'Delete',
                    () => confirmDialog(context, title: 'Delete ${d.name}?', message: 'Departments with employees cannot be deleted.', confirmLabel: 'Delete', danger: true, onConfirm: () {
                      if (d.count > 0) {
                        toast('Reassign its employees first');
                        return;
                      }
                      state.update(() => state.departments.remove(d));
                      toast('Department deleted');
                    }),
                    danger: true,
                  ),
                ]),
                flex: 12,
              ),
            ],
          ),
        ] else
          _OrgChart(state.departments),
      ],
    );
  }
}

class _OrgChart extends StatelessWidget {
  const _OrgChart(this.departments);
  final List<Department> departments;

  Widget _node(String name, String role, {Color color = AppColors.surface, double width = 150}) {
    final dark = color != AppColors.surface;
    return Container(
      width: width,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.secondary)),
      child: Column(children: [
        Text(name, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: dark ? Colors.white : AppColors.text)),
        Text(role, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: dark ? Colors.white : AppColors.textMuted)),
      ]),
    );
  }

  Widget _line([double height = 20]) => Container(width: 2, height: height, color: const Color(0xFFC5CFE0));

  @override
  Widget build(BuildContext context) {
    final teams = departments.where((d) => d.name != 'Human Resources').toList();
    return AppCard(
      title: 'Organization chart',
      note: 'Reporting relationships',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(children: [
          _node('Karim Mansour', 'Chief Executive Officer', color: AppColors.primary, width: 220),
          _line(),
          _node('Nadia Hassan', 'HR Manager', color: AppColors.secondary, width: 200),
          _line(),
          Container(width: (teams.isEmpty ? 0 : teams.length - 1) * 162, height: 2, color: const Color(0xFFC5CFE0)),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final d in teams)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(children: [
                  _line(14),
                  _node(d.manager, '${d.name} Manager'),
                  _line(12),
                  for (final person in d.team)
                    Container(
                      width: 150,
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                      child: Text(person, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
                    ),
                  if (d.count > 4) Text('+${d.count - 4} more', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                ]),
              ),
          ]),
        ]),
      ),
    );
  }
}
