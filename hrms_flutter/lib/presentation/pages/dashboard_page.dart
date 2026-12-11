import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../layout/app_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final activeEmployees = state.employees.where((e) => e.status == 'Active').toList();
    final todayAttendance = state.attendance.where((a) => a.date != null && sameDay(a.date!, state.today) && a.checkInAt != null).toList();
    final presentIds = todayAttendance.map((a) => a.employeeId).whereType<String>().toSet();
    final presentCount = presentIds.length;
    final workingToday = state.isWorkingDay(state.today);
    // Configured weekend days and public holidays are not absence days.
    final absentCount = !workingToday
        ? 0
        : (activeEmployees.length - presentCount).clamp(0, activeEmployees.length);
    final payrollTotal = activeEmployees.fold<double>(0, (sum, e) => sum + e.basic + e.bonus + e.overtime - e.deductions);
    final attendanceRate = !workingToday || activeEmployees.isEmpty
        ? 0.0
        : presentCount * 100 / activeEmployees.length;
    final recentEmployees = [...state.employees]..sort((a, b) => b.hired.compareTo(a.hired));

    Widget people(String title, List<(String, String)> items, {String? badge, String? action, void Function(String name)? onAction}) => AppCard(
          title: title,
          child: Column(children: [
            for (final (name, sub) in items)
              ListRow(title: name, subtitle: sub, badge: badge, actions: [if (action != null) SmallButton(action, () => onAction?.call(name))]),
          ]),
        );

    return PageBody(
      title: 'Dashboard',
      subtitle: '${weekdayName(state.today)}, ${formatDate(state.today)}. Here is what needs your attention.',
      actions: [

        FilledButton(onPressed: () => employeeForm(context, state), child: const Text('Add employee')),
      ],
      children: [
        if (state.loading) const LinearProgressIndicator(),
        if (state.loadError != null) AppCard(title: 'Turso connection error', child: Text(state.loadError!)),
        StatGrid([
          StatData('Total employees', '${state.dashboardSummary['active_employees'] ?? activeEmployees.length}', 'Active employees', AppColors.success),
          StatData('Attendance records today', '${state.dashboardSummary['attendance_records_today'] ?? presentCount}', 'Recorded check-ins', AppColors.success),
          StatData('Absent today', '$absentCount', 'Based on attendance records', AppColors.danger),
          StatData('Pending daily permissions', '${state.pendingDailyPermissions}', 'Awaiting HR approval', AppColors.warning),
          StatData('Total departments', '${state.departments.length}', 'Organization units'),
          StatData('Performance reviews', '${state.dashboardSummary['performance_reviews_this_month'] ?? state.performanceReviews.length}', 'This month', AppColors.secondary),
          StatData('Payroll overview', (state.dashboardSummary['monthly_net_payroll'] ?? state.dashboardSummary['active_monthly_net_payroll'] ?? payrollTotal).toString(), 'Net monthly payroll', AppColors.secondary),
        ]),
        AppCard(
          title: 'Quick actions',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: () => employeeForm(context, state), child: const Text('Add employee')),
            OutlinedButton(onPressed: () => goTo(context, AppPage.payroll.route), child: const Text('Run payroll')),
            OutlinedButton(onPressed: () => announcementForm(context, state), child: const Text('Post announcement')),
            OutlinedButton(onPressed: () => uploadForm(context, state), child: const Text('Upload document')),
            OutlinedButton(onPressed: () => vacancyForm(context, state), child: const Text('New vacancy')),
          ]),
        ),
        Columns(minWidth: 380, flex: const [3, 2], children: [
          AppCard(
            title: 'Today attendance overview',
            note: workingToday ? 'Present / active employees' : 'Weekly day off / public holiday',
            child: LineChart([('Today', attendanceRate)], min: 0, max: 100, suffix: '%'),
          ),
          AppCard(
            title: 'Employees by department',
            child: DonutChart([for (final d in state.departments) (d.name, state.employees.where((e) => e.department == d.name).length.toDouble())], unit: 'employees'),
          ),
        ]),
        Columns(children: [
          AppCard(
            title: 'Employees by department',
            note: 'Current employee count',
            child: BarChart([for (final d in state.departments) (d.name, state.employees.where((e) => e.department == d.name).length.toDouble())]),
          ),
        ]),
        Columns(children: [
          people('Recent employee additions', [for (final e in recentEmployees.take(5)) (e.name, '${e.position} · ${formatDate(e.hired)}')]),
          people('Contracts expiring', [for (final d in state.documents.where((d) => d.status == 'Expiring').take(5)) (d.employee, '${d.type} · ${d.expires == null ? 'Expiry date unavailable' : formatDate(d.expires!)}')], badge: 'Expiring', action: 'View', onAction: (_) => goTo(context, AppPage.documents.route)),
        ]),
      ],
    );
  }
}
