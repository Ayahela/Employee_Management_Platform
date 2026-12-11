import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../pages/attendance_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/departments_page.dart';
import '../pages/documents_page.dart';
import '../pages/employees_page.dart';
import '../pages/daily_permissions_page.dart';
import '../pages/leave_page.dart';
import '../pages/holiday_requests_page.dart';
import '../pages/notifications_page.dart';
import '../pages/payroll_page.dart';
import '../pages/performance_page.dart';
import '../pages/profile_page.dart';
import '../pages/recruitment_page.dart';
import '../pages/reports_page.dart';
import '../pages/roles_page.dart';
import '../pages/settings_page.dart';
import '../state/app_scope.dart';
import 'app_page.dart';
import 'sidebar.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.page});

  final AppPage page;

  /// Remembered across routes.
  static bool collapsed = false;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  Widget _content(String? routeName) {
    final query = Uri.parse(routeName ?? '/').queryParameters;
    return switch (widget.page) {
      AppPage.dashboard => const DashboardPage(),
      AppPage.employees => EmployeesPage(
        initialQuery: query['q'] ?? '',
        initialName: query['newEmployee'] ?? '',
      ),
      AppPage.departments => const DepartmentsPage(),
      AppPage.attendance => const AttendancePage(),
      AppPage.leave => const LeavePage(),
      AppPage.holidayRequests => const HolidayRequestsPage(),
      AppPage.dailyPermissions => const DailyPermissionsPage(),
      AppPage.payroll => const PayrollPage(),
      AppPage.recruitment => const RecruitmentPage(),
      AppPage.performance => const PerformancePage(),
      AppPage.documents => const DocumentsPage(),
      AppPage.notifications => const NotificationsPage(),
      AppPage.reports => const ReportsPage(),
      AppPage.roles => const RolesPage(),
      AppPage.settings => const SettingsPage(),
      AppPage.profile => ProfilePage(
          employeeId: query['id'],
          initialTab: int.tryParse(query['tab'] ?? '') ?? 0,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final routeName = ModalRoute.of(context)?.settings.name;
    final sidebar = Sidebar(
      current: widget.page,
      collapsed: wide && AppShell.collapsed,
      onToggle: wide
          ? () => setState(() => AppShell.collapsed = !AppShell.collapsed)
          : null,
    );
    return Scaffold(
      drawer: wide ? null : Drawer(width: 260, child: sidebar),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (wide) sidebar,
          Expanded(
            child: Column(
              children: [
                _TopBar(page: widget.page, wide: wide),
                Expanded(child: _content(routeName)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.page, required this.wide});

  final AppPage page;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (!wide)
            Builder(
              builder: (c) => IconButton(
                tooltip: 'Open menu',
                icon: const Icon(Icons.menu),
                onPressed: () => Scaffold.of(c).openDrawer(),
              ),
            ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Home / ${page.title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                ),
                Text(
                  page.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (width >= 1100)
            SizedBox(
              width: 300,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search employees',
                  prefixIcon: Icon(Icons.search, size: 18),
                  fillColor: AppColors.background,
                ),
                onSubmitted: (q) => goTo(
                  context,
                  Uri(path: AppPage.employees.route, queryParameters: {'q': q})
                      .toString(),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => goTo(context, AppPage.notifications.route),
            icon: Badge(
              isLabelVisible: state.unread > 0,
              label: Text('${state.unread}'),
              child: const Icon(Icons.notifications_none),
            ),
          ),
          IconButton(
            tooltip: 'Help',
            icon: const Icon(Icons.help_outline),
            onPressed: () => detailDialog(
              context,
              'Help',
              'Shortcuts to common tasks.',
              const [
                ('Add an employee', 'Employees > Add employee'),
                ('Manage public holidays', 'Holidays > Public holidays'),
                ('Review employee leave requests', 'Holiday Requests'),
                ('Submit a daily permission', 'Daily Permissions'),
                ('Print a payslip', 'Payroll > Payslip'),
                ('Change access', 'User Roles & Permissions'),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Profile menu',
            offset: const Offset(0, 48),
            onSelected: (v) {
              switch (v) {
                case 'profile':
                  if (state.employees.isNotEmpty) goTo(context, '${AppPage.profile.route}?id=${state.employees.first.id}');
                case 'settings':
                  goTo(context, AppPage.settings.route);
                case 'out':
                  confirmDialog(
                    context,
                    title: 'Sign out?',
                    message: 'You will need to sign in again.',
                    confirmLabel: 'Sign out',
                    onConfirm: () =>
                        toast('Connect your authentication to sign out'),
                  );
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'profile', child: Text('My profile')),
              PopupMenuItem(value: 'settings', child: Text('Account settings')),
              PopupMenuItem(value: 'out', child: Text('Sign out')),
            ],
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Avatar('HR Manager', radius: 18),
                if (width >= 700) ...const [
                  SizedBox(width: 9),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('HR Manager',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      Text('HR Manager',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                  Icon(Icons.expand_more, size: 18),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
