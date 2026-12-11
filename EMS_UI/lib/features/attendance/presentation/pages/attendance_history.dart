import 'package:ems/app/di/app_services.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/features/leave/domain/entities/leave_entities.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';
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

  Color _statusColor(String? status) => switch (status) {
        'Present' => AppColors.success,
        'Late' => AppColors.warning,
        'Absent' => AppColors.danger,
        'On leave' => AppColors.info,
        'Holiday' => AppColors.secondary,
        _ => AppColors.grey,
      };

  Color _tint(int day) {
    final status = _effectiveStatus(day);
    return switch (status) {
      'Present' => AppColors.successTint,
      'Late' => AppColors.warningTint,
      'Absent' => AppColors.dangerTint,
      'On leave' => AppColors.infoTint,
      'Holiday' => AppColors.secondaryTint,
      'Weekend' => AppColors.primaryTint06,
      _ => AppColors.bg,
    };
  }

  Color _ink(int day) {
    final status = _effectiveStatus(day);
    return switch (status) {
      'Present' => AppColors.success,
      'Late' => AppColors.warning,
      'Absent' => AppColors.danger,
      'On leave' => AppColors.info,
      'Holiday' => AppColors.secondary,
      _ => AppColors.ink,
    };
  }

  BoxDecoration get _cardStyle => BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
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
    final today = DateTime.now();

    return AppBackground(
      showBack: false,
      child: RefreshIndicator(
        onRefresh: reload,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 6, bottom: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const PageHeader('Attendance', subtitle: 'Your daily record, month by month'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              decoration: _cardStyle,
              child: Column(children: [
                Row(children: [
                  _MonthButton(icon: Icons.chevron_left_rounded, onTap: () => _shift(-1)),
                  Expanded(
                    child: Column(children: [
                      Text(
                        monthName(_month.month).toUpperCase(),
                        style: const TextStyle(
                          fontFamily: AppFonts.mono,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_month.year}',
                        style: const TextStyle(fontFamily: AppFonts.mono, fontSize: 10, color: AppColors.grey),
                      ),
                    ]),
                  ),
                  _MonthButton(icon: Icons.chevron_right_rounded, onTap: () => _shift(1)),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                    Expanded(
                      child: Center(
                        child: Text(
                          d,
                          style: const TextStyle(
                            fontFamily: AppFonts.mono,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: AppColors.grey,
                          ),
                        ),
                      ),
                    ),
                ]),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: 7,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 5,
                  crossAxisSpacing: 5,
                  children: [
                    for (var i = 0; i < offset; i++) const SizedBox(),
                    for (var d = 1; d <= daysInMonth; d++)
                      GestureDetector(
                        onTap: () => setState(() => _selected = d),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: d == _selected ? AppColors.primary : _tint(d),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: (d == today.day && _month.month == today.month && _month.year == today.year && d != _selected)
                                  ? AppColors.accent
                                  : const Color(0x00000000),
                            ),
                          ),
                          child: Text(
                            '$d',
                            style: TextStyle(
                              fontFamily: AppFonts.mono,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: d == _selected ? Colors.white : _ink(d),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const Wrap(spacing: 12, runSpacing: 6, children: [
                  _Legend(AppColors.success, 'Present'),
                  _Legend(AppColors.warning, 'Late'),
                  _Legend(AppColors.danger, 'Absent'),
                  _Legend(AppColors.info, 'On leave'),
                  _Legend(AppColors.secondary, 'Holiday'),
                  _Legend(AppColors.grey, 'Weekend'),
                ]),
              ]),
            ),
            const SizedBox(height: 10),
            Row(children: [
              _StatBox('$present', 'Present', AppColors.success),
              const SizedBox(width: 6),
              _StatBox('$lateDays', 'Late', AppColors.warning),
              const SizedBox(width: 6),
              _StatBox('$absent', 'Absent', AppColors.danger),
              const SizedBox(width: 6),
              _StatBox(clock(minutes), 'Hours', AppColors.info),
            ]),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              decoration: _cardStyle,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(
                      fullDate(selectedDate),
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: AppColors.ink),
                    ),
                  ),
                  if (status != null)
                    StatusPill(
                      record != null && record.lateMinutes > 0
                          ? '${record.status} · ${record.lateMinutes}m'
                          : (record?.status ?? status),
                      color: _statusColor(record?.status ?? status),
                    ),
                ]),
                const SizedBox(height: 8),
                const Divider(height: 1),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    ),
                  )
                else if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(_error!,
                        style: const TextStyle(color: AppColors.danger, fontSize: 12.5, fontWeight: FontWeight.w500)),
                  )
                else if (record == null) ...[
                  _line(
                    'Status',
                    holiday != null
                        ? 'Holiday · $holiday'
                        : approvedLeave != null
                            ? 'On leave · $approvedLeave'
                            : (status ?? 'No record for this day'),
                    last: earlyDep == null,
                  ),
                  if (earlyDep != null) _line('Early departure', 'Approved · $earlyDep', last: true),
                ] else ...[
                  _line('Check in', to12h(record.checkIn)),
                  _line('Check out', to12h(record.checkOut)),
                  _line('Worked', record.workedMinutes == 0 ? '--:--' : clock(record.workedMinutes)),
                  _line('Status', record.status, last: earlyDep == null),
                  if (earlyDep != null) _line('Early departure', 'Approved · $earlyDep', last: true),
                ],
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _line(String label, String value, {bool last = false}) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(children: [
              Expanded(
                child: Text(label, style: const TextStyle(fontSize: 12.5, color: AppColors.grey)),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ]),
          ),
          if (!last) const Divider(height: 1),
        ],
      );
}

class _MonthButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _MonthButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: SizedBox(
            width: 30,
            height: 30,
            child: Icon(icon, size: 18, color: AppColors.inkSoft),
          ),
        ),
      );
}

class _Legend extends StatelessWidget {
  final Color color;
  final String text;
  const _Legend(this.color, this.text);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(fontSize: 10.5, color: AppColors.grey, fontWeight: FontWeight.w500),
        ),
      ]);
}

class _StatBox extends StatelessWidget {
  final String value, label;
  final Color color;
  const _StatBox(this.value, this.label, this.color);

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.4,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 3),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Container(width: 4, height: 4, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.4,
                    color: AppColors.grey,
                  ),
                ),
              ),
            ]),
          ]),
        ),
      );
}
