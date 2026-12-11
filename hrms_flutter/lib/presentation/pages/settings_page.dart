import 'package:flutter/material.dart';

import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

enum _Preview { none, loading, empty, error }

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  _Preview _preview = _Preview.none;

  void _reset() => setState(() => _preview = _Preview.none);

  void _editWeekendDays(AppState state) {
    final s = state.attendanceSettings;
    final dayOptions = [for (final d in sundayFirstWeekdays) weekdayNameFromNumber(d)];
    final initialWeekends = [
      for (final d in sundayFirstWeekdays)
        if (s.weekendDays.contains(d)) weekdayNameFromNumber(d),
    ].join(',');
    formDialog(
      context,
      title: 'Weekend days',
      subtitle: 'Choose which days of the week are non-working days across attendance and leave.',
      fields: [
        Field('weekends', 'Weekend days', type: FieldType.multiChoice, options: dayOptions, initial: initialWeekends),
      ],
      validate: (v) {
        final count = v['weekends']!.split(',').where((e) => e.isNotEmpty).length;
        if (count >= 7) return 'At least one working day is required per week.';
        return null;
      },
      onSubmit: (v) async {
        final chosenNames = v['weekends']!.split(',').where((e) => e.isNotEmpty).toSet();
        final weekendDays = {
          for (final d in sundayFirstWeekdays)
            if (chosenNames.contains(weekdayNameFromNumber(d))) d,
        };
        final error = await state.saveAttendanceSettings(s.copyWith(weekendDays: weekendDays));
        toast(error ?? 'Weekend days updated');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.attendanceSettings;

    return PageBody(
      title: 'Settings',
      subtitle: 'Company preferences and UI reference.',
      actions: [
        OutlinedButton(
          onPressed: () => _editWeekendDays(state),
          child: const Text('Edit weekend days'),
        ),
        FilledButton(
          onPressed: () => formDialog(
            context,
            title: 'Company settings',
            fields: const [
              Field('name', 'Company name', required: true),
              Field('start', 'Work day starts', type: FieldType.time, initial: '09:00'),
              Field('grace', 'Late grace (minutes)', type: FieldType.number, initial: '15'),
              Field('currency', 'Currency', type: FieldType.choice, options: ['USD', 'EUR', 'EGP', 'SAR'], initial: 'USD'),
            ],
            onSubmit: (_) => toast('Settings storage is not connected yet'),
          ),
          child: const Text('Edit company settings'),
        ),
      ],
      children: [
        AppCard(
          title: 'Company',
          child: DetailGrid([
            const ('Company name', '[Company name]'),
            ('Weekend days', formatWeekendNames(state.weekendDays)),
            ('Working hours', '${formatMinutes(s.startMinutes)} · ${s.workHours}h/day, ${s.graceMinutes} minute grace'),
            const ('Currency', 'USD'),
          ]),
        ),
        AppCard(
          title: 'Preview page states',
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.loading), child: const Text('Loading')),
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.empty), child: const Text('Empty')),
            OutlinedButton(onPressed: () => setState(() => _preview = _Preview.error), child: const Text('Error')),
            OutlinedButton(onPressed: () => toast('Changes saved'), child: const Text('Success toast')),
            OutlinedButton(onPressed: _reset, child: const Text('Clear')),
          ]),
        ),
        switch (_preview) {
          _Preview.none => const SizedBox.shrink(),
          _Preview.loading => const LoadingState(),
          _Preview.empty => AppCard(child: EmptyState(actionLabel: 'Clear preview', onAction: _reset)),
          _Preview.error => AppCard(child: ErrorState(onRetry: _reset)),
        },
      ],
    );
  }
}
