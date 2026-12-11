import 'package:ems/features/dashboard/domain/entities/employee_dashboard_data.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:ems/features/notifications/presentation/models/notification_type_presentation.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/state/punch_state.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';
import 'package:ems/shared/presentation/widgets/navy_panel.dart';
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
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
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
    final greeting = now.hour < 12 ? 'Good Morning' : (now.hour < 17 ? 'Good Afternoon' : 'Good Evening');
    final t = _today;
    final d = _dashboard;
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
      backgroundColor: AppColors.card,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 34, top: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            Expanded(
              child: Text(
                '$greeting, ${Session.firstName}! \u{1F44B}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.5,
                  color: AppColors.ink,
                ),
              ),
            ),
            _SquareIconButton(
              icon: Icons.refresh_rounded,
              onTap: _loading ? null : reload,
            ),
          ]),
          const SizedBox(height: 12),
          _todayCard(now, t, worked),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_error!,
                  style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w500)),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _InfoBox(Icons.login_rounded, 'Check In', to12h(t?.checkIn), AppColors.success)),
            const SizedBox(width: 8),
            Expanded(child: _InfoBox(Icons.logout_rounded, 'Check Out', to12h(t?.checkOut), AppColors.danger)),
            const SizedBox(width: 8),
            Expanded(
              child: _InfoBox(
                Icons.timer_outlined,
                'Late',
                !checkedIn ? '--' : ((t?.lateMinutes ?? 0) > 0 ? '${t!.lateMinutes} min' : 'On time'),
                AppColors.warning,
              ),
            ),
          ]),
          const SizedBox(height: 22),
          const SectionTitle('Monthly attendance'),
          if (_loading || d == null)
            _skeletonCard()
          else
            Row(children: [
              Expanded(child: _StatTile('Present', '${d.presentDays}', Icons.check_circle_outline_rounded, AppColors.success)),
              const SizedBox(width: 8),
              Expanded(child: _StatTile('Late days', '${d.lateDays}', Icons.schedule_rounded, AppColors.warning)),
              const SizedBox(width: 8),
              Expanded(child: _StatTile('Absences', '${d.absentDays}', Icons.event_busy_rounded, AppColors.danger)),
            ]),
          const SizedBox(height: 22),
          const SectionTitle('Leave overview'),
          if (_loading || d == null)
            _skeletonCard()
          else
            Row(children: [
              Expanded(
                child: _OverviewTile(
                  'Remaining leave',
                  d.hasLeaveBalance ? d.leaveRemaining.toStringAsFixed(1) : '—',
                  d.hasLeaveBalance ? 'of ${d.leaveTotal.toStringAsFixed(1)} days' : 'No balance record',
                  Icons.beach_access_rounded,
                  AppColors.secondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _OverviewTile(
                  'Pending requests',
                  '${d.pendingLeaveRequests}',
                  'Awaiting HR review',
                  Icons.pending_actions_rounded,
                  AppColors.warning,
                ),
              ),
            ]),
          const SizedBox(height: 22),
          const SectionTitle('Current month salary'),
          if (_loading || d == null)
            _skeletonCard()
          else
            GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const MonoLabel('Net salary'),
                  const Spacer(),
                  StatusPill(
                    d.salaryStatus ?? 'No payroll record',
                    color: d.salaryStatus == null ? AppColors.grey : AppColors.success,
                  ),
                ]),
                const SizedBox(height: 8),
                Text(
                  d.currentMonthNetSalary == null ? 'Not generated' : money(d.currentMonthNetSalary!, _currency),
                  style: const TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(child: _MiniAmount('Bonuses', d.monthBonuses, AppColors.success, _currency)),
                  Container(width: 1, height: 26, color: AppColors.line),
                  const SizedBox(width: 12),
                  Expanded(child: _MiniAmount('Deductions', d.monthDeductions, AppColors.danger, _currency)),
                ]),
              ]),
            ),
          const SizedBox(height: 22),
          const SectionTitle('Performance'),
          if (_loading || d == null)
            _skeletonCard()
          else
            InkWell(
              onTap: _openPerformance,
              borderRadius: BorderRadius.circular(16),
              child: GlassCard(
                child: Row(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.infoTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.insights_rounded, color: AppColors.info, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        d.performanceScore == null ? 'No rating yet' : 'Latest score ${d.performanceScore!.toStringAsFixed(1)}',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.ink),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Goals, evaluations, feedback and improvement plans',
                        style: TextStyle(fontSize: 11.5, color: AppColors.grey),
                      ),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.grey, size: 20),
                ]),
              ),
            ),
          const SizedBox(height: 22),
          const SectionTitle('Upcoming holidays'),
          if (_loading || d == null)
            _skeletonCard()
          else if (d.upcomingHolidays.isEmpty)
            _emptyCard('No upcoming holidays have been added.')
          else
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                for (var i = 0; i < d.upcomingHolidays.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: AppColors.warningTint,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.event_rounded, color: AppColors.warning, size: 14),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          d.upcomingHolidays[i].$2,
                          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13, color: AppColors.ink),
                        ),
                      ),
                      Text(
                        slashDate(d.upcomingHolidays[i].$1),
                        style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10.5, color: AppColors.grey),
                      ),
                    ]),
                  ),
                ],
              ]),
            ),
          const SizedBox(height: 22),
          Row(children: [
            const Expanded(child: SectionTitle('Recent notifications')),
            TextButton(onPressed: _openNotifications, child: const Text('View all')),
          ]),
          if (_loading || d == null)
            _skeletonCard()
          else if (d.recentNotifications.isEmpty)
            _emptyCard('No notifications yet.')
          else
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                for (var i = 0; i < d.recentNotifications.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  InkWell(
                    onTap: _openNotifications,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(children: [
                        Icon(d.recentNotifications[i].type.icon, color: d.recentNotifications[i].type.color, size: 17),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(
                              d.recentNotifications[i].title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.ink),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              d.recentNotifications[i].body,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11.5, color: AppColors.grey),
                            ),
                          ]),
                        ),
                        if (!d.recentNotifications[i].isRead) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                          ),
                        ],
                      ]),
                    ),
                  ),
                ],
              ]),
            ),
          const SizedBox(height: 22),
          const SectionTitle('Recent activity'),
          if (_loading || d == null)
            _skeletonCard()
          else if (d.recentActivities.isEmpty)
            _emptyCard('No activity has been recorded yet.')
          else
            GlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(children: [
                for (var i = 0; i < d.recentActivities.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  _activity(d.recentActivities[i]),
                ],
              ]),
            ),
          const SizedBox(height: 10),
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
                ? 'Checked in at ${to12h(today.checkIn)}${today.status == 'Late' ? ' · late' : ''}'
                : (today.status == 'On leave' ? 'On leave today' : 'Not checked in yet');
    return NavyPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const MonoLabel('Today', color: Color(0xFF9FB4CE)),
          const Spacer(),
          Text(
            fullDate(now),
            style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10, color: Color(0xFF9FB4CE)),
          ),
        ]),
        const SizedBox(height: 16),
        const MonoLabel('Worked hours', color: Color(0xFF8CA3BF), tracking: 1.6),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(
            worked == null ? '--:--' : clock(worked),
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 34,
              height: 1.08,
              fontWeight: FontWeight.w600,
              letterSpacing: -1.6,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              worked == null ? '' : 'hrs',
              style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10.5, color: Color(0xFF8CA3BF)),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x1FFFFFFF),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: const Color(0x24FFFFFF)),
          ),
          child: Text(
            status.toUpperCase(),
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 9,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.9,
              color: Colors.white,
            ),
          ),
        ),
      ]),
    );
  }

  Widget _activity(DashboardActivity activity) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(children: [
          Icon(_activityIcon(activity.type), color: AppColors.secondary, size: 16),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                activity.type,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5, color: AppColors.ink),
              ),
              const SizedBox(height: 2),
              Text(
                activity.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.35, color: AppColors.grey),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Text(
            slashDate(activity.date),
            style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10, color: AppColors.grey),
          ),
        ]),
      );

  IconData _activityIcon(String type) => switch (type) {
    'Attendance' => Icons.access_time_rounded,
    'Bonus' => Icons.card_giftcard_rounded,
    'Deduction' => Icons.remove_circle_outline_rounded,
    'Performance' => Icons.insights_rounded,
    _ => Icons.history_rounded,
  };

  Widget _skeletonCard() => GlassCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 9, width: 90, color: AppColors.surfaceMuted),
          const SizedBox(height: 9),
          Container(height: 9, width: 160, color: AppColors.surfaceMuted),
          const SizedBox(height: 9),
          Container(height: 9, width: 120, color: AppColors.surfaceMuted),
        ]),
      );

  Widget _emptyCard(String message) => GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(children: [
          Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(color: AppColors.surfaceMuted, shape: BoxShape.circle),
            child: const Icon(Icons.inbox_rounded, size: 15, color: AppColors.grey),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 12.5, height: 1.45, color: AppColors.grey)),
          ),
        ]),
      );
}

class _SquareIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _SquareIconButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.line),
            ),
            child: Icon(icon, size: 18, color: AppColors.inkSoft),
          ),
        ),
      );
}

class _InfoBox extends StatelessWidget {
  final IconData icon;
  final String title, value;
  final Color color;
  const _InfoBox(this.icon, this.title, this.value, this.color);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(10, 11, 10, 11),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 8),
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: AppColors.grey,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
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
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 15),
            const Spacer(),
            Container(width: 5, height: 5, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 21,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.7,
              color: AppColors.grey,
            ),
          ),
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
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title.toUpperCase(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 8.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.7,
                  color: AppColors.grey,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 21,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.8,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 10.5, height: 1.3, color: AppColors.grey),
          ),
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
        Container(width: 3, height: 26, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 8.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: AppColors.grey,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              money(amount, currency),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
            ),
          ]),
        ),
      ]);
}
