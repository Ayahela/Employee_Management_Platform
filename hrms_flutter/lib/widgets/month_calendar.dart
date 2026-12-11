import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common.dart';

/// [marks] maps a day number to a label and the status that sets its colour.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({super.key, required this.month, this.marks = const {}, this.selectedDay, this.onSelect});
  final DateTime month;
  final Map<int, (String, String)> marks;
  final int? selectedDay;
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    // Sunday-first grid.
    final offset = DateTime(month.year, month.month, 1).weekday % 7;
    final days = DateTime(month.year, month.month + 1, 0).day;
    // Capped so day cells stay compact on wide screens.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(children: [
      Row(children: [
        for (final d in const ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'])
          Expanded(child: Center(child: Text(d, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textMuted)))),
      ]),
      const SizedBox(height: 6),
      GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: 1.15,
        children: [
          for (var i = 0; i < offset; i++) const SizedBox(),
          for (var day = 1; day <= days; day++) _day(day),
        ],
      ),
        ]),
      ),
    );
  }

  Widget _day(int day) {
    final weekday = DateTime(month.year, month.month, day).weekday;
    final weekend = weekday == DateTime.friday || weekday == DateTime.saturday;
    final mark = marks[day] ?? (weekend ? ('Weekend', 'Draft') : null);
    final (bg, fg) = mark == null ? (AppColors.surface, AppColors.text) : StatusBadge.tone(mark.$2);
    return Tooltip(
      message: mark?.$1 ?? 'Working day',
      child: InkWell(
        onTap: onSelect == null ? null : () => onSelect!(day),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: day == selectedDay ? AppColors.primary : AppColors.border, width: day == selectedDay ? 2 : 1),
          ),
          alignment: Alignment.center,
          child: Text('$day', style: TextStyle(fontWeight: FontWeight.w600, color: fg)),
        ),
      ),
    );
  }
}
