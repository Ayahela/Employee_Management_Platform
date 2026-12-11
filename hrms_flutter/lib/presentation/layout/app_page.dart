import 'package:flutter/material.dart';

enum AppPage {
  dashboard('/', 'Dashboard', Icons.dashboard_outlined, 'Overview'),
  employees('/employees', 'Employees', Icons.people_outline, 'People'),
  departments('/departments', 'Departments', Icons.account_tree_outlined),
  attendance('/attendance', 'Attendance', Icons.schedule),
  leave('/leave', 'Leave Management', Icons.event_available_outlined),
  earlyDeparture('/early-departure', 'Early Departure', Icons.exit_to_app_outlined),
  payroll('/payroll', 'Payroll & Salaries', Icons.payments_outlined, 'Finance & talent'),
  recruitment('/recruitment', 'Recruitment', Icons.work_outline),
  performance('/performance', 'Performance', Icons.trending_up),
  documents('/documents', 'Documents & Contracts', Icons.description_outlined, 'Workspace'),
  notifications('/notifications', 'Notifications', Icons.notifications_none),
  reports('/reports', 'Reports & Analytics', Icons.bar_chart),
  roles('/roles', 'User Roles & Permissions', Icons.verified_user_outlined, 'System'),
  settings('/settings', 'Settings', Icons.tune),
  profile('/profile', 'Employee Profile', Icons.person_outline);

  const AppPage(this.route, this.title, this.icon, [this.group]);

  final String route;
  final String title;
  final IconData icon;
  final String? group;

  /// Profile routes carry the employee code from the users table.
  static AppPage fromRoute(String? name) {
    final path = Uri.parse(name ?? '/').path;
    return values.firstWhere((p) => p.route == path, orElse: () => dashboard);
  }
}

void goTo(BuildContext context, String route) =>
    Navigator.pushNamed(context, route);
