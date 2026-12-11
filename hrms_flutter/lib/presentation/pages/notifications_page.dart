import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../domain/entities/notification.dart';
import '../layout/app_page.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _tabs = ['Unread', 'All', 'Early Departure', 'Attendance', 'Contract', 'Announcement', 'Manage announcements'];
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final items = state.notifications.where((n) => switch (_tab) { 0 => !n.read, 1 => true, _ => n.category == _tabs[_tab] }).toList();

    return PageBody(
      title: 'Notifications',
      subtitle: 'Alerts, reminders and company announcements.',
      actions: [
        OutlinedButton(
          onPressed: () => state.markNotificationsRead().then((error)=>toast(error ?? 'All notifications marked as read in Turso')),
          child: const Text('Mark all as read'),
        ),
        FilledButton(onPressed: () => announcementForm(context, state), child: const Text('Create announcement')),
      ],
      children: [
        PageTabs(labels: _tabs, selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        if (_tab < 6)
          AppCard(
            child: items.isEmpty
                ? const EmptyState(title: "You're all caught up", message: 'No notifications here.')
                : Column(children: [
                    for (final n in items)
                      ListRow(title: n.message, subtitle: '${n.category} · ${n.when}', avatar: n.category, bold: !n.read, actions: [
                        SmallButton('Open', () {
                          state.markNotificationRead(n);
                          if (n.route == AppPage.notifications.route) {
                            setState(() => _tab = 6);
                          } else {
                            goTo(context, n.route);
                          }
                        }),
                      ]),
                  ]),
          )
        else
          AppTable<Announcement>(
            title: 'Announcements',
            rows: state.announcements,
            minWidth: 1100,
            searchText: (a) => '${a.title} ${a.body}',
            filters: [TableFilter('Status', const ['Published', 'Scheduled', 'Draft'], (a) => a.status)],
            columns: [
              Col('Title', (a) => textCell(a.title), flex: 15, sort: (a) => a.title),
              Col('Description', (a) => Text(a.body, maxLines: 2, overflow: TextOverflow.ellipsis), flex: 22),
              Col('Audience', (a) => textCell(a.audience), flex: 11),
              Col('Publication date', (a) => textCell(formatDate(a.date)), sort: (a) => a.date),
              Col('Status', (a) => StatusBadge(a.status), flex: 8, sort: (a) => a.status),
              Col(
                'Actions',
                (a) => Wrap(spacing: 4, runSpacing: 4, children: [
                  SmallButton('Publish', a.status == 'Published' ? null : () => state.updateAnnouncementStatus(a,'Published').then((error)=>toast(error ?? 'Announcement published in Turso'))),
                  SmallButton(
                    'Delete',
                    () => confirmDialog(context, title: 'Delete announcement?', message: a.title, confirmLabel: 'Delete', danger: true, onConfirm: () {
                      state.deleteAnnouncement(a).then((error)=>toast(error ?? 'Announcement deleted from Turso'));
                    }),
                    danger: true,
                  ),
                ]),
                flex: 13,
              ),
            ],
          ),
      ],
    );
  }
}
