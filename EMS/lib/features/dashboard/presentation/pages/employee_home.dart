import 'package:ems/features/dashboard/domain/entities/employee_dashboard_data.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:ems/features/notifications/presentation/models/notification_type_presentation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/state/punch_state.dart';
import 'package:ems/features/notifications/domain/entities/notification_models.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';
import 'package:ems/features/notifications/presentation/pages/notifications_history_screen.dart';
import 'package:ems/features/performance/presentation/pages/performance_screen.dart';

class EmployeeHome extends StatefulWidget {
  const EmployeeHome({super.key});

  @override
  State<EmployeeHome> createState() => _EmployeeHomeState();
}

class _EmployeeHomeState extends State<EmployeeHome> with TabReload<EmployeeHome> {
  @override
  int get tabIndex => 0;

  AttendanceDay? _today;
  EmployeeDashboardData? _dashboard;
  String _currency = 'USD';
  bool _loading = true;
  bool _busy = false;
  String? _error;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted && !_busy) reload();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Future<void> reload() async {
    try {
      final values = await Future.wait([
        AppServices.attendance.today(),
        AppServices.loadEmployeeDashboard(),
        AppServices.employee.currency(),
      ]);
      if (!mounted) return;
      setState(() {
        _today = values[0] as AttendanceDay?;
        _dashboard = values[1] as EmployeeDashboardData;
        _currency = values[2] as String;
        _loading = false;
        _error = null;
      });
      _updatePunchState();
    } catch (e) {
      debugPrint('EMPLOYEE DASHBOARD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your dashboard from Turso. Check your connection and database schema.';
      });
    }
  }

  Future<void> _punch() async {
    if (_busy) return;
    setState(() => _busy = true);
    _updatePunchState();
    String message;
    try {
      message = await AppServices.attendance.punch();
    } catch (e) {
      debugPrint('PUNCH ERROR: $e');
      message = 'Could not record attendance. Please try again.';
    }
    await reload();
    if (!mounted) return;
    setState(() => _busy = false);
    _updatePunchState();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
  }

  void _updatePunchState() {
    final t = _today;
    final checkedIn = t?.checkIn != null;
    final checkedOut = t?.checkOut != null;
    final onLeave = t != null && t.status == 'On leave' && !checkedIn;
    final buttonColor = onLeave || checkedOut
        ? AppColors.grey
        : (checkedIn ? AppColors.danger : AppColors.primary);
    final buttonLabel = onLeave
        ? 'You are on leave today'
        : checkedOut
            ? 'Attendance complete for today'
            : checkedIn
                ? 'Tap to check out'
                : 'Tap to check in';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      punchState.color.value = buttonColor;
      punchState.enabled.value = !(onLeave || checkedOut) && !_loading;
      punchState.label.value = buttonLabel;
      punchState.busy.value = _busy;
      punchState.onPunch = _punch;
    });
  }

  void _openPerformance() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const PerformanceScreen()));
  }

  void _openNotifications() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsHistoryScreen())).then((_) => reload());
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final t = _today;
    final d = _dashboard;
    final greeting = now.hour < 12 ? 'Good Morning' : (now.hour < 17 ? 'Good Afternoon' : 'Good Evening');
    final checkedIn = t?.checkIn != null;
    final checkedOut = t?.checkOut != null;
    int? worked;
    final inMinutes = minutesOf(t?.checkIn);
    if (inMinutes != null) {
      final outMinutes = checkedOut ? minutesOf(t?.checkOut) : now.hour * 60 + now.minute;
      if (outMinutes != null && outMinutes >= inMinutes) worked = outMinutes - inMinutes;
    }
    _updatePunchState();

    return RefreshIndicator(
      onRefresh: reload,
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 30),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$greeting, ${Session.firstName}! 👋', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.ink)),
              const SizedBox(height: 4),
              const Text('Have a productive day at work', style: TextStyle(fontSize: 12, color: AppColors.grey)),
            ])),
            IconButton(onPressed: _loading ? null : reload, icon: const Icon(Icons.refresh_rounded, color: AppColors.primary)),
          ]),
          const SizedBox(height: 14),
          _todayCard(now, t, worked),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 10), child: Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600))),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _InfoBox(Icons.login_rounded, 'Check In', to12h(t?.checkIn), AppColors.success)),
            const SizedBox(width: 8),
            Expanded(child: _InfoBox(Icons.logout_rounded, 'Check Out', to12h(t?.checkOut), AppColors.danger)),
            const SizedBox(width: 8),
            Expanded(child: _InfoBox(Icons.timer_outlined, 'Late', !checkedIn ? '--' : ((t?.lateMinutes ?? 0) > 0 ? '${t!.lateMinutes} min' : 'On time'), AppColors.warning)),
          ]),
          const SizedBox(height: 18),
          const SectionTitle('Monthly Attendance Statistics'),
          if (_loading || d == null)
            _loadingCard()
          else
            Row(children: [
              Expanded(child: _StatTile('Present', '${d.presentDays}', Icons.check_circle_outline_rounded, AppColors.success)),
              const SizedBox(width: 8),
              Expanded(child: _StatTile('Late Days', '${d.lateDays}', Icons.schedule_rounded, AppColors.warning)),
              const SizedBox(width: 8),
              Expanded(child: _StatTile('Absences', '${d.absentDays}', Icons.event_busy_rounded, AppColors.danger)),
            ]),
          const SizedBox(height: 18),
          const SectionTitle('Permissions & Holidays'),
          if (_loading || d == null)
            _loadingCard()
          else
            Row(children: [
              Expanded(
                child: _OverviewTile(
                  'Next Holiday',
                  d.upcomingHolidays.isEmpty ? 'None' : d.upcomingHolidays.first.$2,
                  d.upcomingHolidays.isEmpty ? 'No upcoming company holidays' : slashDate(d.upcomingHolidays.first.$1),
                  Icons.beach_access_rounded,
                  AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _OverviewTile('Pending Requests', '${d.pendingLeaveRequests}', 'Leave & early-departure requests awaiting HR', Icons.pending_actions_rounded, AppColors.warning)),
            ]),
          const SizedBox(height: 18),
          const SectionTitle('Current Month Salary'),
          if (_loading || d == null)
            _loadingCard()
          else
            GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                const Expanded(child: Text('Net Salary', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink))),
                Text(d.currentMonthNetSalary == null ? 'Not generated' : money(d.currentMonthNetSalary!, _currency), style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary)),
              ]),
              const SizedBox(height: 5),
              Text('Status: ${d.salaryStatus ?? 'No payroll record yet'}', style: const TextStyle(fontSize: 11, color: AppColors.grey)),
              const Divider(height: 20),
              Row(children: [
                Expanded(child: _MiniAmount('Bonuses', d.monthBonuses, AppColors.success, _currency)),
                const SizedBox(width: 10),
                Expanded(child: _MiniAmount('Deductions', d.monthDeductions, AppColors.danger, _currency)),
              ]),
            ])),
          const SizedBox(height: 18),
          const SectionTitle('Performance Rating'),
          if (_loading || d == null)
            _loadingCard()
          else
            InkWell(
              onTap: _openPerformance,
              borderRadius: BorderRadius.circular(20),
              child: GlassCard(bordered: true, child: Row(children: [
                Container(padding: const EdgeInsets.all(11), decoration: BoxDecoration(color: AppColors.info.withAlpha(22), borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.insights_rounded, color: AppColors.info, size: 25)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.performanceScore == null ? 'No rating yet' : 'Latest score: ${d.performanceScore!.toStringAsFixed(1)}', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
                  const SizedBox(height: 3),
                  const Text('Goals, evaluations, manager feedback and improvement plans', style: TextStyle(fontSize: 10, color: AppColors.grey)),
                ])),
                const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
              ])),
            ),
          const SizedBox(height: 18),
          const SectionTitle('Upcoming Holidays'),
          if (_loading || d == null)
            _loadingCard()
          else if (d.upcomingHolidays.isEmpty)
            _emptyCard('No upcoming holidays have been added.')
          else
            GlassCard(child: Column(children: [
              for (final holiday in d.upcomingHolidays)
                Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Row(children: [
                  const Icon(Icons.event_rounded, color: AppColors.warning, size: 19),
                  const SizedBox(width: 9),
                  Expanded(child: Text(holiday.$2, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink))),
                  Text(slashDate(holiday.$1), style: const TextStyle(fontSize: 11, color: AppColors.grey)),
                ])),
            ])),
          const SizedBox(height: 18),
          Row(children: [
            const Expanded(child: SectionTitle('Recent Notifications')),
            TextButton(onPressed: _openNotifications, child: const Text('View all')),
          ]),
          if (_loading || d == null)
            _loadingCard()
          else if (d.recentNotifications.isEmpty)
            _emptyCard('No notifications yet.')
          else
            for (final item in d.recentNotifications)
              Padding(padding: const EdgeInsets.only(bottom: 7), child: InkWell(
                onTap: _openNotifications,
                borderRadius: BorderRadius.circular(16),
                child: GlassCard(child: Row(children: [
                  Icon(item.type.icon, color: item.type.color, size: 21),
                  const SizedBox(width: 9),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(item.title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                    Text(item.body, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.grey)),
                  ])),
                  if (!item.isRead) Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle)),
                ])),
              )),
          const SizedBox(height: 18),
          const SectionTitle('Recent Activities'),
          if (_loading || d == null)
            _loadingCard()
          else if (d.recentActivities.isEmpty)
            _emptyCard('No activity has been recorded yet.')
          else
            for (final activity in d.recentActivities) _activity(activity),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Widget _todayCard(DateTime now, AttendanceDay? today, int? worked) {
    final status = today == null
        ? 'Not checked in yet'
        : today.checkOut != null
            ? 'Checked out at ${to12h(today.checkOut)}'
            : today.checkIn != null
                ? 'Checked in at ${to12h(today.checkIn)}${today.status == 'Late' ? ' (late)' : ''}'
                : (today.status == 'On leave' ? 'On leave today' : 'Not checked in yet');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: AppColors.primary.withAlpha(80), blurRadius: 16, offset: const Offset(0, 6))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Today's Attendance Status", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(fullDate(now), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        const SizedBox(height: 10),
        const Text('Worked Hours', style: TextStyle(color: Colors.white70, fontSize: 12)),
        Text(worked == null ? '--:--' : clock(worked), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: Colors.white.withAlpha(45), borderRadius: BorderRadius.circular(20)), child: Text(status, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))),
      ]),
    );
  }

  Widget _activity(DashboardActivity activity) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: GlassCard(child: Row(children: [
      Icon(_activityIcon(activity.type), color: AppColors.primary, size: 19),
      const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(activity.type, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
        Text(activity.message, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.grey)),
      ])),
      const SizedBox(width: 6),
      Text(slashDate(activity.date), style: const TextStyle(fontSize: 10, color: AppColors.grey)),
    ])),
  );

  IconData _activityIcon(String type) => switch (type) {
    'Attendance' => Icons.access_time_rounded,
    'Bonus' => Icons.card_giftcard_rounded,
    'Deduction' => Icons.remove_circle_outline_rounded,
    'Performance' => Icons.insights_rounded,
    _ => Icons.history_rounded,
  };

  Widget _loadingCard() => const Padding(padding: EdgeInsets.all(12), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))));
  Widget _emptyCard(String message) => GlassCard(child: Text(message, style: const TextStyle(fontSize: 12, color: AppColors.grey)));
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String title, value;
  final Color color;
  const _InfoBox(this.icon, this.title, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Icon(icon, color: color, size: 22),
      const SizedBox(height: 6),
      Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 2),
      Text(value, textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    ]),
  );
}

class _StatTile extends StatelessWidget {
  final String title, value;
  final IconData icon;
  final Color color;
  const _StatTile(this.title, this.value, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 7),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
    child: Column(children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(height: 5),
      Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: color)),
      Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.grey)),
    ]),
  );
}

class _OverviewTile extends StatelessWidget {
  final String title, value, subtitle;
  final IconData icon;
  final Color color;
  const _OverviewTile(this.title, this.value, this.subtitle, this.icon, this.color);
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(17)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: color, size: 21),
      const SizedBox(height: 7),
      Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
      Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.ink)),
      const SizedBox(height: 2),
      Text(subtitle, style: const TextStyle(fontSize: 9, color: AppColors.grey)),
    ]),
  );
}

class _MiniAmount extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final String currency;
  const _MiniAmount(this.title, this.amount, this.color, this.currency);
  @override
  Widget build(BuildContext context) => Row(children: [
    Icon(title == 'Bonuses' ? Icons.add_circle_outline_rounded : Icons.remove_circle_outline_rounded, color: color, size: 17),
    const SizedBox(width: 6),
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 10, color: AppColors.grey)),
      Text(money(amount, currency), style: TextStyle(fontWeight: FontWeight.w900, color: color, fontSize: 12)),
    ])),
  ]);
}
