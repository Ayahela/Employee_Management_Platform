import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../state/app_scope.dart';
import 'app_page.dart';

class Sidebar extends StatelessWidget {
  const Sidebar({
    super.key,
    required this.current,
    required this.collapsed,
    this.onToggle,
  });

  final AppPage current;
  final bool collapsed;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = current == AppPage.profile ? AppPage.employees : current;
    int badge(AppPage p) => switch (p) {
          AppPage.leave => state.pendingLeaves,
          AppPage.earlyDeparture => state.earlyDepartureRequests.where((r) => '${r['status']}' == 'Pending').length,
          AppPage.notifications => state.unread,
          AppPage.documents =>
            state.documents.where((d) => d.status == 'Expiring').length,
          _ => 0,
        };

    return Material(
      color: AppColors.primary,
      child: SizedBox(
        width: collapsed ? 72 : 252,
        child: ListView(
          padding: const EdgeInsets.all(10),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Text(
                      'H',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  if (!collapsed) ...const [
                    SizedBox(width: 10),
                    Text(
                      'HRMS',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            for (final page in AppPage.values.where((p) => p != AppPage.profile && p != AppPage.roles && p != AppPage.settings)) ...[
              if (!collapsed && page.group != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                  child: Text(
                    page.group!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFB9C6E0),
                    ),
                  ),
                ),
              _item(context, page, page == active, badge(page)),
            ],
            if (onToggle != null)
              IconButton(
                tooltip: collapsed ? 'Expand sidebar' : 'Collapse sidebar',
                color: Colors.white,
                onPressed: onToggle,
                icon: Icon(
                  collapsed
                      ? Icons.keyboard_double_arrow_right
                      : Icons.keyboard_double_arrow_left,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _item(BuildContext context, AppPage page, bool selected, int count) {
    final color = selected ? AppColors.primary : const Color(0xFFE4EAF7);
    final icon = Icon(page.icon, size: 19, color: color);
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Tooltip(
        message: collapsed ? page.title : '',
        child: Material(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              final scaffold = Scaffold.maybeOf(context);
              if (scaffold?.isDrawerOpen ?? false) scaffold!.closeDrawer();
              if (page != current) goTo(context, page.route);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
              child: collapsed
                  ? Center(
                      child: Badge(
                        isLabelVisible: count > 0,
                        backgroundColor: AppColors.warning,
                        smallSize: 8,
                        child: icon,
                      ),
                    )
                  : Row(
                      children: [
                        icon,
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            page.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (count > 0)
                          Badge(
                            backgroundColor: AppColors.warning,
                            textColor: AppColors.text,
                            label: Text('$count'),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
