import 'dart:async';
import 'package:ems/app/di/app_services.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/features/attendance/presentation/pages/absence_screen.dart';
import 'package:ems/features/holidays/presentation/pages/holidays_screen.dart';
import 'package:ems/features/leave/domain/entities/leave_entities.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/empty_state.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';
import 'package:flutter/material.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> with TabReload<LeaveScreen> {
  @override
  int get tabIndex => 1;

  Timer? _autoSync;

  @override
  void initState() {
    super.initState();
    _autoSync = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) reload();
    });
  }

  @override
  void dispose() {
    _autoSync?.cancel();
    super.dispose();
  }

  int _tab = 0; // 0 = Holiday Requests, 1 = Daily Permission
  List<LeaveBalance> _balances = const [];
  List<LeaveRequestItem> _leaveRequests = const [];
  List<EarlyDepartureRequest> _earlyRequests = const [];
  bool _loading = true;
  String? _error;

  @override
  Future<void> reload() async {
    try {
      final results = await Future.wait([
        AppServices.leave.balances(),
        AppServices.leave.leaveRequests(),
        AppServices.leave.earlyDepartures(),
      ]);
      if (!mounted) return;
      setState(() {
        _balances = results[0] as List<LeaveBalance>;
        _leaveRequests = results[1] as List<LeaveRequestItem>;
        _earlyRequests = results[2] as List<EarlyDepartureRequest>;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('LEAVE LOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load leave data. Check your connection.';
      });
    }
  }

  Future<void> _openLeaveForm() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LeaveRequestSheet(balances: _balances),
    );
    if (sent == true && mounted) {
      reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leave request submitted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _openEarlyForm() async {
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _EarlyDepartureSheet(),
    );
    if (sent == true && mounted) {
      reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daily permission request submitted.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _cancelLeave(LeaveRequestItem r) async {
    final confirmed = await _confirmCancel(
      'Cancel your ${r.type} leave (${r.fromDate} to ${r.toDate})?',
    );
    if (!confirmed) return;
    try {
      await AppServices.leave.cancelLeaveRequest(r.id);
      if (!mounted) return;
      reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leave request cancelled.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('CANCEL LEAVE ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not cancel the request.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _cancelEarly(EarlyDepartureRequest r) async {
    final confirmed = await _confirmCancel(
      'Cancel your daily permission request for today at ${to12h(r.departureTime)}?',
    );
    if (!confirmed) return;
    try {
      await AppServices.leave.cancelEarlyDeparture(r.id);
      if (!mounted) return;
      reload();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request cancelled.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      debugPrint('CANCEL ERROR: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not cancel the request.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<bool> _confirmCancel(String message) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel request?'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Color _statusColor(String s) => switch (s.toLowerCase()) {
        'approved' => AppColors.success,
        'rejected' => AppColors.danger,
        _ => AppColors.warning,
      };

  String _label(String type) =>
      type.isEmpty ? type : type[0].toUpperCase() + type.substring(1);

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      showBack: false,
      child: RefreshIndicator(
        onRefresh: reload,
        color: AppColors.primary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(top: 6, bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader('Leave', subtitle: 'Balances and requests on record'),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _tabChip('Holiday requests', 0)),
                  const SizedBox(width: 8),
                  Expanded(child: _tabChip('Daily permission', 1)),
                ],
              ),
              const SizedBox(height: 16),
              if (_tab == 0) ..._buildFullLeaveTab() else ..._buildEarlyTab(),
              const SizedBox(height: 14),
              const SectionTitle('More'),
              _linkTile(
                Icons.event_busy_rounded,
                'Absence',
                'Recorded absences and missed working days',
                AppColors.danger,
                () => context.push(const AbsenceScreen()),
              ),
              const SizedBox(height: 8),
              _linkTile(
                Icons.beach_access_rounded,
                'Holidays',
                'Company and public holidays',
                AppColors.warning,
                () => context.push(const HolidaysScreen()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabChip(String label, int index) {
    final selected = _tab == index;
    return Material(
      color: selected ? AppColors.primary : AppColors.card,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.line,
            ),
          ),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontFamily: AppFonts.mono,
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
              color: selected ? Colors.white : AppColors.inkSoft,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFullLeaveTab() => [
        Row(
          children: [
            Expanded(
              child: GlassButton(
                'Request Holiday',
                onTap: _openLeaveForm,
                small: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GlassButton(
                'Request Permission',
                onTap: _openEarlyForm,
                small: true,
                quiet: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        const SectionTitle('My leave requests'),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(18),
            child: Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (_error != null)
          Text(
            _error!,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
          )
        else if (_leaveRequests.isEmpty)
          const EmptyState(
            'No leave requests yet.',
            icon: Icons.event_note_rounded,
          )
        else
          for (final r in _leaveRequests) _leaveTile(r),
      ];

  List<Widget> _buildEarlyTab() {
    final pending =
        _earlyRequests.where((r) => r.status.toLowerCase() == 'pending').length;
    final approved =
        _earlyRequests.where((r) => r.status.toLowerCase() == 'approved').length;
    final rejected =
        _earlyRequests.where((r) => r.status.toLowerCase() == 'rejected').length;

    return [
      Row(
        children: [
          _statBox('Pending', '$pending', AppColors.warning),
          const SizedBox(width: 6),
          _statBox('Approved', '$approved', AppColors.success),
          const SizedBox(width: 6),
          _statBox('Rejected', '$rejected', AppColors.danger),
        ],
      ),
      const SizedBox(height: 14),
      SizedBox(
        width: double.infinity,
        child: GlassButton(
          'Request Permission',
          onTap: _openEarlyForm,
        ),
      ),
      const SizedBox(height: 22),
      const SectionTitle('My daily permission requests'),
      if (_loading)
        const Padding(
          padding: EdgeInsets.all(18),
          child: Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        )
      else if (_error != null)
        Text(
          _error!,
          style: const TextStyle(
            color: AppColors.danger,
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
          ),
        )
      else if (_earlyRequests.isEmpty)
        const EmptyState(
          'No daily permission requests yet.',
          icon: Icons.schedule_rounded,
        )
      else
        for (final r in _earlyRequests) _earlyTile(r),
    ];
  }

  Widget _statBox(String label, String count, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.line),
          ),
          child: Column(
            children: [
              Text(
                count,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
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
                ],
              ),
            ],
          ),
        ),
      );

  Widget _leaveTile(LeaveRequestItem r) {
    final color = _statusColor(r.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 26,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_label(r.type)} leave · ${r.days} day(s)',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${r.fromDate} → ${r.toDate}',
                  style: const TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.grey,
                  ),
                ),
                if (r.reason.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    r.reason,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(r.status, color: color),
              if (r.isPending)
                TextButton(
                  onPressed: () => _cancelLeave(r),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _earlyTile(EarlyDepartureRequest r) {
    final color = _statusColor(r.status);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 3,
            height: 26,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${r.requestDate} · ${to12h(r.departureTime)}',
                  style: const TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
                if (r.reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    r.reason,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.grey,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusPill(r.status, color: color),
              if (r.isPending)
                TextButton(
                  onPressed: () => _cancelEarly(r),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _linkTile(
    IconData icon,
    String text,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) =>
      Material(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withAlpha(20),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(icon, color: color, size: 17),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        text,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13.5,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.grey,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      );
}

class _LeaveRequestSheet extends StatefulWidget {
  const _LeaveRequestSheet({required this.balances});
  final List<LeaveBalance> balances;

  @override
  State<_LeaveRequestSheet> createState() => _LeaveRequestSheetState();
}

class _LeaveRequestSheetState extends State<_LeaveRequestSheet> {
  String _type = 'Annual';
  DateTime _from = DateTime.now();
  DateTime _to = DateTime.now();
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  Set<int> _weekendDays = const {DateTime.friday, DateTime.saturday};
  Set<String> _holidayKeys = const {};

  @override
  void initState() {
    super.initState();
    _loadCalendarRules();
  }

  Future<void> _loadCalendarRules() async {
    try {
      final cfg = await AppServices.attendance.settings();
      final hols = await AppServices.attendance.holidays();
      if (!mounted) return;
      setState(() {
        _weekendDays = cfg.weekendDays;
        _holidayKeys = {for (final h in hols) isoDate(h.$1)};
      });
    } catch (_) {}
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  int get _workingDays {
    var count = 0;
    for (
      var d = DateTime.utc(_from.year, _from.month, _from.day);
      !d.isAfter(DateTime.utc(_to.year, _to.month, _to.day));
      d = d.add(const Duration(days: 1))
    ) {
      final key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      if (!_weekendDays.contains(d.weekday) && !_holidayKeys.contains(key)) {
        count++;
      }
    }
    return count;
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : (_to.isBefore(_from) ? _from : _to),
      firstDate: isFrom ? today : _from,
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isFrom) {
          _from = picked;
          if (_to.isBefore(_from)) _to = _from;
        } else {
          _to = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final days = _workingDays;
    if (days <= 0) {
      setState(() {
        _error = 'Selected dates only fall on weekends or holidays.';
      });
      return;
    }
    if (_type != 'Unpaid') {
      final bal = widget.balances
          .where((b) => b.type.toLowerCase() == _type.toLowerCase())
          .firstOrNull;
      if (bal != null && days > bal.left) {
        setState(() {
          _error =
              'Not enough $_type balance (${bal.left.toStringAsFixed(0)} day(s) left).';
        });
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppServices.leave.requestLeave(
        type: _type,
        fromDate: isoDate(_from),
        toDate: isoDate(_to),
        days: days,
        reason: _reason.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('LEAVE REQUEST ERROR: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Request Holiday',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in AppServices.leave.leaveTypes)
                  ChoiceChip(
                    label: Text(t),
                    selected: _type == t,
                    labelStyle: TextStyle(
                      fontSize: 11.5,
                      fontWeight:
                          _type == t ? FontWeight.w600 : FontWeight.w500,
                      color: _type == t ? Colors.white : AppColors.inkSoft,
                    ),
                    onSelected: (_) => setState(() => _type = t),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: true),
                    icon: const Icon(Icons.calendar_today_rounded, size: 16),
                    label: Text(
                      'From: ${isoDate(_from)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isFrom: false),
                    icon: const Icon(Icons.event_rounded, size: 16),
                    label: Text(
                      'To: ${isoDate(_to)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Working days: $_workingDays day(s)',
              style: const TextStyle(
                fontFamily: AppFonts.mono,
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _reason,
              maxLines: 2,
              decoration: const InputDecoration(hintText: 'Reason (optional)'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: _busy
                  ? const CircularProgressIndicator()
                  : GlassButton('Send request', onTap: _submit),
            ),
          ],
        ),
      );
}

class _EarlyDepartureSheet extends StatefulWidget {
  const _EarlyDepartureSheet();

  @override
  State<_EarlyDepartureSheet> createState() => _EarlyDepartureSheetState();
}

class _EarlyDepartureSheetState extends State<_EarlyDepartureSheet> {
  TimeOfDay _time = TimeOfDay.now();
  final _reason = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  String get _hhmm =>
      '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && mounted) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    final reason = _reason.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = 'Please enter a reason.');
      return;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selectedDay = today;
    if (selectedDay == today &&
        (_time.hour * 60 + _time.minute) <=
            (now.hour * 60 + now.minute)) {
      setState(() {
        _error = 'Departure time must be later than the current time.';
      });
      return;
    }
    try {
      final cfg = await AppServices.attendance.settings();
      final hols = await AppServices.attendance.holidays();
      final holKeys = {for (final h in hols) isoDate(h.$1)};
      if (cfg.weekendDays.contains(selectedDay.weekday) ||
          holKeys.contains(isoDate(selectedDay))) {
        if (!mounted) return;
        setState(() {
          _error = 'Selected date is a weekend or company holiday.';
        });
        return;
      }
      final endMinutes = cfg.startMinutes + (cfg.workHours * 60).round();
      final depMinutes = _time.hour * 60 + _time.minute;
      if (depMinutes <= cfg.startMinutes || depMinutes >= endMinutes) {
        if (!mounted) return;
        setState(() {
          _error = 'Departure time must be during working hours.';
        });
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await AppServices.leave.requestEarlyDeparture(
        requestDate: isoDate(today),
        departureTime: _hhmm,
        reason: reason,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('EARLY DEPARTURE SUBMIT ERROR: $e');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = '$e'.replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Request Permission',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.today_rounded,
                          size: 16,
                          color: AppColors.grey,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Today · ${isoDate(DateTime.now())}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.inkSoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time_rounded, size: 16),
                    label: Text(
                      to12h(_hhmm),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _reason,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Reason (required)'),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: AppColors.danger,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Center(
              child: _busy
                  ? const CircularProgressIndicator()
                  : GlassButton('Send request', onTap: _submit),
            ),
          ],
        ),
      );
}
