import 'package:flutter/material.dart';

import '../extensions/employee_photo_x.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/config/turso_config.dart';
import '../layout/app_page.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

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
          for (final (title, sub, badge) in items) ListRow(title: title, subtitle: sub, avatar: e.name, image: e.photo, badge: badge),
        ]);

    final content = switch (_tab) {
      0 => DetailGrid([
          ('Full name', e.name), ('Email', e.email), ('Phone', e.phone.isEmpty ? 'Not provided' : e.phone),
          ('Date of birth', 'Not provided'), ('Address', 'Not provided'), ('Emergency contact', 'Not provided'),
        ]),
      1 => DetailGrid([
          ('Employee ID', e.id), ('Department', e.department), ('Job position', e.position),
          ('Employment date', formatDate(e.hired)), ('Manager', managers.isEmpty ? '-' : managers.first.manager), ('Contract', 'Not specified'),
        ]),
      2 => rows([for(final a in state.attendance.where((a)=>a.employeeId==e.dbId))
        (a.date==null?'Date unavailable':formatDate(a.date!), 'In ${a.checkIn} · Out ${a.checkOut}', a.status)]),
      3 => rows([for(final r in state.earlyDepartureRequests.where((r)=>'${r['employee_id']}'==e.dbId))
        ('${r['request_date']}', 'Departure ${r['departure_time']} · ${r['reason']??''}', '${r['status']}')]),
      4 => Column(children: [
          ListRow(title: DateTime.now().toIso8601String().substring(0,7), subtitle: 'Net ${money(e.net)} · ${e.payStatus}', avatar: e.name, image: e.photo, actions: [SmallButton('Payslip', () => payslipDialog(context, e))]),
        ]),
      _ when TursoConfig.configured => Column(children: [
          if (state.documents.where((d) => d.employeeId == e.dbId).isEmpty)
            const Padding(padding: EdgeInsets.all(12), child: Text('No documents uploaded yet.')),
          for (final d in state.documents.where((d) => d.employeeId == e.dbId))
            ListRow(title: d.type, subtitle: 'Uploaded ${formatDate(d.uploaded)}', avatar: 'PDF', badge: d.status, actions: [
              SmallButton('Open', () => openDocument(state, d)),
            ]),
        ]),
      _ => const EmptyState(title: 'Turso is not connected', message: 'Connect to Turso to load employee documents.'),
    };

    return PageBody(
      title: e.name,
      subtitle: '${e.position}, ${e.department}',
      actions: [
        OutlinedButton(onPressed: () => goTo(context, AppPage.employees.route), child: const Text('Back to directory')),
        OutlinedButton(onPressed: () => uploadForm(context, state, e), child: const Text('Upload document')),
        FilledButton(onPressed: () => employeeForm(context, state, e), child: const Text('Edit profile')),
      ],
      children: [
        AppCard(child: ListRow(title: e.name, subtitle: '${e.id} · ${e.email}', image: e.photo, badge: e.status)),
        PageTabs(
          labels: const ['Personal Information', 'Job Information', 'Attendance History', 'Early Departure History', 'Salary Information', 'Documents'],
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
        ),
        AppCard(child: content),
      ],
    );
  }
}
