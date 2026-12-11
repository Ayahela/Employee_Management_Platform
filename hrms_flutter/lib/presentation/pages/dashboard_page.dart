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
    final pending = state.earlyDepartureRequests.where((r) => '${r['status']}' == 'Pending').toList();
    final activeEmployees = state.employees.where((e) => e.status == 'Active').toList();
    final todayAttendance = state.attendance.where((a) => a.date != null && sameDay(a.date!, state.today) && a.checkInAt != null).toList();
    final presentIds = todayAttendance.map((a) => a.employeeId).whereType<String>().toSet();
    final presentCount = presentIds.length;
    // Annual leave requests are intentionally out of scope; absence is based
    // only on active employees who have no check-in record today.
    final absentCount = (activeEmployees.length - presentCount).clamp(0, activeEmployees.length);
    final payrollTotal = activeEmployees.fold<double>(0, (sum, e) => sum + e.basic + e.bonus + e.overtime - e.deductions);
    final attendanceRate = activeEmployees.isEmpty ? 0.0 : presentCount * 100 / activeEmployees.length;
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
          StatData('Pending permissions', '${state.dashboardSummary['pending_early_departure_requests'] ?? pending.length}', 'Early-departure requests', AppColors.warning),
          StatData('Total departments', '${state.departments.length}', 'Organization units'),
          StatData('Performance reviews', '${state.dashboardSummary['performance_reviews_this_month'] ?? state.performanceReviews.length}', 'This month', AppColors.secondary),
          StatData('Payroll overview', (state.dashboardSummary['monthly_net_payroll'] ?? state.dashboardSummary['active_monthly_net_payroll'] ?? payrollTotal).toString(), 'Net monthly payroll', AppColors.secondary),
        ]),
        AppCard(
          title: 'Quick actions',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton(onPressed: () => employeeForm(context, state), child: const Text('Add employee')),
            OutlinedButton(onPressed: () => goTo(context, AppPage.earlyDeparture.route), child: const Text('Review early-departure permissions')),
            OutlinedButton(onPressed: () => goTo(context, AppPage.payroll.route), child: const Text('Run payroll')),
            OutlinedButton(onPressed: () => announcementForm(context, state), child: const Text('Post announcement')),
            OutlinedButton(onPressed: () => uploadForm(context, state), child: const Text('Upload document')),
            OutlinedButton(onPressed: () => vacancyForm(context, state), child: const Text('New vacancy')),
          ]),
        ),
        Columns(minWidth: 380, flex: const [3, 2], children: [
          AppCard(
            title: 'Today attendance overview',
            note: 'Present / active employees',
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
          AppCard(
            title: 'Early-departure requests',
            note: 'Requests stored in Turso',
            child: BarChart([('Pending', pending.length.toDouble()), ('Approved', state.earlyDepartureRequests.where((r) => '${r['status']}' == 'Approved').length.toDouble()), ('Rejected', state.earlyDepartureRequests.where((r) => '${r['status']}' == 'Rejected').length.toDouble())], color: AppColors.primary),
          ),
          AppCard(
            title: 'Pending early-departure approvals',
            child: pending.isEmpty
                ? const EmptyState(title: "You're all caught up", message: 'No requests are waiting.')
                : Column(children: [
                    for (final r in pending.take(3))
                      ListRow(title: state.employees.where((e) => e.dbId == '${r['employee_id']}').firstOrNull?.name ?? 'Employee ${r['employee_id']}', subtitle: '${r['request_date']} · ${r['departure_time']} · ${r['reason'] ?? ''}', actions: [
                        SmallButton('Approve', () => state.reviewEarlyDeparture('${r['id']}', 'Approved').then((err) => toast(err ?? 'Request approved'))),
                        SmallButton('Reject', () => state.reviewEarlyDeparture('${r['id']}', 'Rejected').then((err) => toast(err ?? 'Request rejected')), danger: true),
                      ]),
                  ]),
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
