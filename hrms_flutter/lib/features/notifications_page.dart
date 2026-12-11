import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../layout/app_page.dart';
import '../widgets/app_table.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'actions.dart';

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  static const _tabs = ['Unread', 'All', 'Leave', 'Attendance', 'Contract', 'Announcement', 'Manage announcements'];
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
          onPressed: () {
            state.update(() {
              for (final n in state.notifications) {
                n.read = true;
              }
            });
            toast('All notifications marked as read');
          },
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
                          state.update(() => n.read = true);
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
                  SmallButton('Publish', a.status == 'Published' ? null : () {
                    state.update(() => a.status = 'Published');
                    toast('Announcement published');
                  }),
                  SmallButton(
                    'Delete',
                    () => confirmDialog(context, title: 'Delete announcement?', message: a.title, confirmLabel: 'Delete', danger: true, onConfirm: () {
                      state.update(() => state.announcements.remove(a));
                      toast('Announcement deleted');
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
