import 'package:ems/app/di/app_services.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/features/leave/domain/entities/leave_entities.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:flutter/material.dart';

class AttendanceHistory extends StatefulWidget {
  const AttendanceHistory({super.key});

  @override
  State<AttendanceHistory> createState() => _AttendanceHistoryState();
}

class _AttendanceHistoryState extends State<AttendanceHistory> with TabReload<AttendanceHistory> {
  @override
  int get tabIndex => 2;

  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  int _selected = DateTime.now().day;
  Map<int, AttendanceDay> _days = {};
  Map<int, String> _holidays = {};
  Map<int, String> _approvedLeaves = {};
  Map<int, String> _earlyDepartures = {};
  Set<int> _weekendDays = const {DateTime.friday, DateTime.saturday};
  AttendanceSettings _settings = const AttendanceSettings();
  bool _loading = true;
  String? _error;

  @override
  Future<void> reload() async {
    try {
      final results = await Future.wait([
        AppServices.attendance.month(_month.year, _month.month),
        AppServices.attendance.holidaysInMonth(_month.year, _month.month),
        AppServices.attendance.settings(),
        AppServices.leave.leaveRequests(),
        AppServices.leave.earlyDepartures(),
      ]);
      final rows = results[0] as List<AttendanceDay>;
      final holidays = results[1] as Map<int, String>;
      final settings = results[2] as AttendanceSettings;
      final leaves = results[3] as List<LeaveRequestItem>;
      final early = results[4] as List<EarlyDepartureRequest>;

      final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
      final leaveDays = <int, String>{};
      for (final l in leaves) {
        if (l.status.toLowerCase() != 'approved') continue;
        final from = DateTime.tryParse(l.fromDate);
        final to = DateTime.tryParse(l.toDate) ?? from;
        if (from == null || to == null) continue;
        for (var d = 1; d <= daysInMonth; d++) {
          final day = DateTime(_month.year, _month.month, d);
          final f = DateTime(from.year, from.month, from.day);
          final t = DateTime(to.year, to.month, to.day);
          if (!day.isBefore(f) && !day.isAfter(t)) {
            leaveDays[d] = '${l.type} leave';
          }
        }
      }

      final earlyMap = <int, String>{};
      for (final e in early) {
        if (e.status.toLowerCase() != 'approved') continue;
        final dt = DateTime.tryParse(e.requestDate);
        if (dt != null && dt.year == _month.year && dt.month == _month.month) {
          earlyMap[dt.day] = to12h(e.departureTime);
        }
      }

      if (!mounted) return;
      setState(() {
        _days = {for (final r in rows) (DateTime.tryParse(r.date)?.day ?? 0): r};
        _holidays = holidays;
        _settings = settings;
        _weekendDays = settings.weekendDays;
        _approvedLeaves = leaveDays;
        _earlyDepartures = earlyMap;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('ATTENDANCE ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your attendance. Check your connection.';
      });
    }
  }

  void _shift(int delta) {
    final next = DateTime(_month.year, _month.month + delta);
    final now = DateTime.now();
    setState(() {
      _month = next;
      _selected = next.year == now.year && next.month == now.month ? now.day : 1;
      _loading = true;
    });
    reload();
  }

  bool _isWeekend(int day) =>
      _weekendDays.contains(DateTime(_month.year, _month.month, day).weekday);

  DateTime? get _hireDate {
    final raw = Session.user?['hire_date']?.toString();
    if (raw == null || raw.isEmpty) return null;
    final dt = DateTime.tryParse(raw);
    return dt == null ? null : DateTime(dt.year, dt.month, dt.day);
  }

  bool _isImplicitAbsent(int day) {
    if (_days.containsKey(day) || _holidays.containsKey(day) || _isWeekend(day) || _approvedLeaves.containsKey(day)) {
      return false;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(_month.year, _month.month, day);
    final hire = _hireDate;
    if (hire != null && target.isBefore(hire)) return false;
    // Only count implicit absences from the start of the current month or after the first recorded attendance.
    final monthStart = DateTime(now.year, now.month, 1);
    if (target.isBefore(monthStart) && _days.isEmpty) return false;
    if (target.isBefore(today)) return true;
    if (target == today) {
      return (now.hour * 60 + now.minute) > (_settings.startMinutes + _settings.graceMinutes);
    }
    return false;
  }

  String? _effectiveStatus(int day) {
    final rec = _days[day];
    if (rec != null) return rec.status;
    if (_holidays.containsKey(day)) return 'Holiday';
    if (_approvedLeaves.containsKey(day)) return 'On leave';
    if (_isWeekend(day)) return 'Weekend';
    if (_isImplicitAbsent(day)) return 'Absent';
    return null;
  }

  Color _tint(int day) {
    final status = _effectiveStatus(day);
    return switch (status) {
      'Present' => AppColors.success.withAlpha(45),
      'Late' => AppColors.warning.withAlpha(60),
      'Absent' => AppColors.danger.withAlpha(45),
      'On leave' => AppColors.info.withAlpha(45),
      'Holiday' => AppColors.secondary.withAlpha(50),
      'Weekend' => AppColors.grey.withAlpha(30),
      _ => AppColors.bg,
    };
  }

  BoxDecoration get _cardStyle => BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withAlpha(10), blurRadius: 12, offset: const Offset(0, 4))],
      );

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final present = _days.values.where((d) => d.status == 'Present' || d.status == 'Late').length;
    final lateDays = _days.values.where((d) => d.status == 'Late' || d.lateMinutes > 0).length;
    var absent = 0;
    for (var d = 1; d <= daysInMonth; d++) {
      if (_effectiveStatus(d) == 'Absent') absent++;
    }
    final minutes = _days.values.fold<int>(0, (a, d) => a + d.workedMinutes);
    final offset = DateTime(_month.year, _month.month, 1).weekday - 1;
    final record = _days[_selected];
    final holiday = _holidays[_selected];
    final approvedLeave = _approvedLeaves[_selected];
    final earlyDep = _earlyDepartures[_selected];
    final status = _effectiveStatus(_selected);
    final selectedDate = DateTime(_month.year, _month.month, _selected);

    return AppBackground(
      showBack: false,
      child: RefreshIndicator(
        onRefresh: reload,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Attendance History', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: _cardStyle,
              child: Column(children: [
                Row(children: [
                  IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
                  Expanded(
                    child: Text('${monthName(_month.month)} ${_month.year}',
                        textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                  ),
                  IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
                ]),
                Row(children: [
                  for (final d in const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'])
                    Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.grey)))),
                ]),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  children: [
                    for (var i = 0; i < offset; i++) const SizedBox(),
                    for (var d = 1; d <= daysInMonth; d++)
                      GestureDetector(
                        onTap: () => setState(() => _selected = d),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: d == _selected ? AppColors.primary : _tint(d),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text('$d',
                              style: TextStyle(fontWeight: FontWeight.w700, color: d == _selected ? Colors.white : AppColors.ink)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                const Wrap(spacing: 12, runSpacing: 4, children: [
                  _Legend(AppColors.success, 'Present'),
                  _Legend(AppColors.warning, 'Late'),
                  _Legend(AppColors.danger, 'Absent'),
                  _Legend(AppColors.info, 'On leave'),
                  _Legend(AppColors.secondary, 'Holiday'),
                  _Legend(AppColors.grey, 'Weekend'),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              _StatBox('$present', 'Present', AppColors.success),
              const SizedBox(width: 8),
              _StatBox('$lateDays', 'Late', AppColors.warning),
              const SizedBox(width: 8),
              _StatBox('$absent', 'Absent', AppColors.danger),
              const SizedBox(width: 8),
              _StatBox(clock(minutes), 'Total Hours', AppColors.info),
            ]),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: _cardStyle,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(fullDate(selectedDate), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
                const SizedBox(height: 10),
                if (_loading)
                  const Center(child: CircularProgressIndicator())
                else if (_error != null)
                  Text(_error!, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600))
                else if (record == null) ...[
                  _line(
                    'Status',
                    holiday != null
                        ? 'Holiday: $holiday'
                        : approvedLeave != null
                            ? 'On leave ($approvedLeave)'
                            : (status ?? 'No record for this day'),
                    switch (status) {
                      'Absent' => AppColors.danger,
                      'On leave' => AppColors.info,
                      'Holiday' => AppColors.secondary,
                      _ => AppColors.grey,
                    },
                  ),
                  if (earlyDep != null) _line('Early Departure', 'Approved ($earlyDep)', AppColors.info),
                ] else ...[
                  _line('Check In', to12h(record.checkIn), AppColors.success),
                  _line('Check Out', to12h(record.checkOut), AppColors.danger),
                  _line('Worked', record.workedMinutes == 0 ? '--:--' : clock(record.workedMinutes), AppColors.info),
                  _line('Status', record.lateMinutes > 0 ? '${record.status} (${record.lateMinutes} min)' : record.status, AppColors.warning),
                  if (earlyDep != null) _line('Early Departure', 'Approved ($earlyDep)', AppColors.info),
                ],
              ]),
            ),
            const SizedBox(height: 20),
          ]),
        ),
      ),
    );
  }

  Widget _line(String label, String value, Color color) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.ink))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.grey)),
        ]),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend(this.color, this.text);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(fontSize: 10, color: AppColors.grey, fontWeight: FontWeight.w600)),
      ]);
}

class _StatBox extends StatelessWidget {
  final String value, label;
  final Color color;
  const _StatBox(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: color.withAlpha(30), borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            Text(value, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: color)),
            Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.grey)),
          ]),
        ),
      );
}
