import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../layout/app_page.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'actions.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, this.employeeId, this.initialTab = 0});
  final String? employeeId;
  final int initialTab;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late int _tab = widget.initialTab.clamp(0, 5);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final matches = state.employees.where((x) => x.id == widget.employeeId);
    if (matches.isEmpty) {
      return Center(
        child: EmptyState(title: 'Employee not found', message: 'Pick someone from the directory.', actionLabel: 'Open directory', onAction: () => goTo(context, AppPage.employees.route)),
      );
    }
    final e = matches.first;
    final managers = state.departments.where((d) => d.name == e.department);

    Widget rows(List<(String, String, String?)> items) => Column(children: [
          for (final (title, sub, badge) in items) ListRow(title: title, subtitle: sub, avatar: e.name, badge: badge),
        ]);

    final content = switch (_tab) {
      0 => DetailGrid([
          ('Full name', e.name), ('Email', e.email), ('Phone', '+20 100 000 0000'),
          ('Date of birth', '14 April 1993'), ('Address', 'Cairo, Egypt'), ('Emergency contact', '+20 100 111 1111'),
        ]),
      1 => DetailGrid([
          ('Employee ID', e.id), ('Department', e.department), ('Job position', e.position),
          ('Employment date', formatDate(e.hired)), ('Manager', managers.isEmpty ? '-' : managers.first.manager), ('Contract', 'Full time, fixed term'),
        ]),
      2 => rows(const [
          ('26 November 2026', 'In 08:56 · in progress', 'Present'),
          ('25 November 2026', 'In 09:18 · out 17:35', 'Late'),
          ('24 November 2026', 'In 08:49 · out 17:04', 'Present'),
        ]),
      3 => rows(const [
          ('Annual leave', '10-14 Aug 2026', 'Approved'),
          ('Sick leave', '3 Jun 2026', 'Approved'),
          ('Unpaid leave', '12 Apr 2026', 'Rejected'),
        ]),
      4 => Column(children: [
          for (final month in const ['November 2026', 'October 2026', 'September 2026'])
            ListRow(title: month, subtitle: 'Net ${money(e.net)}', avatar: e.name, actions: [SmallButton('Payslip', () => payslipDialog(context, e))]),
        ]),
      _ => Column(children: [
          for (final doc in const ['Employment contract', 'National ID copy', 'Non-disclosure agreement'])
            ListRow(title: '$doc.pdf', subtitle: 'Uploaded ${formatDate(e.hired)}', avatar: 'PDF', actions: [
              SmallButton('Preview', () => toast('File preview is not connected yet')),
              SmallButton('Download', () => toast('Download is not connected yet')),
            ]),
        ]),
    };

    return PageBody(
      title: e.name,
      subtitle: '${e.position}, ${e.department}',
      actions: [
        OutlinedButton(onPressed: () => goTo(context, AppPage.employees.route), child: const Text('Back to directory')),
        OutlinedButton(onPressed: () => uploadForm(context, state), child: const Text('Upload document')),
        FilledButton(onPressed: () => employeeForm(context, state, e), child: const Text('Edit profile')),
      ],
      children: [
        AppCard(child: ListRow(title: e.name, subtitle: '${e.id} · ${e.email}', badge: e.status)),
        PageTabs(
          labels: const ['Personal Information', 'Job Information', 'Attendance History', 'Leave History', 'Salary Information', 'Documents'],
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
        ),
        AppCard(child: content),
      ],
    );
  }
}
