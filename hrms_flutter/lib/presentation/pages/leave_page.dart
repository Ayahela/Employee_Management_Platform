import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../core/widgets/month_calendar.dart';
import '../../domain/entities/leave_request.dart';
import '../forms/hr_forms.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class LeavePage extends StatefulWidget {
  const LeavePage({super.key});

  @override
  State<LeavePage> createState() => _LeavePageState();
}

class _LeavePageState extends State<LeavePage> {
  int _tab = 0;
  late DateTime _month = DateTime(
    AppScope.of(context).today.year,
    AppScope.of(context).today.month,
  );

  void _addHoliday(AppState state) {
    formDialog(
      context,
      title: 'Add public holiday',
      subtitle: 'Add one general holiday for the whole company by date and occasion. Example: 10 October — 6 October holiday (observed).',
      submitLabel: 'Add public holiday',
      fields: const [
        Field('date', 'Date', type: FieldType.date, required: true),
        Field('name', 'Holiday occasion / name', required: true),
      ],
      onSubmit: (v) async {
        final error = await state.addHoliday(DateTime.parse(v['date']!), v['name']!);
        toast(error ?? 'Public holiday added');
      },
    );
  }

  Map<int, (String, String)> _holidayMarks(AppState state) {
    final marks = <int, (String, String)>{};
    for (final holiday in state.holidays) {
      if (holiday.date.year == _month.year && holiday.date.month == _month.month) {
        marks[holiday.date.day] = (holiday.name, 'Completed');
      }
    }
    return marks;
  }

  Widget _calendarTab(AppState state) {
    final inMonth = state.holidays
        .where((h) => h.date.year == _month.year && h.date.month == _month.month)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          title: 'Company holiday calendar: ${monthName(_month)}',
          note: 'Green dates are company-wide public holidays · Weekend days follow Attendance Settings',
          child: Column(
            children: [
              MonthNav(month: _month, onChange: (m) => setState(() => _month = m)),
              MonthCalendar(
                month: _month,
                marks: _holidayMarks(state),
                weekendDays: state.weekendDays,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppTable<Holiday>(
          title: 'Public holidays in ${monthName(_month)}',
          rows: inMonth,
          minWidth: 640,
          searchText: (h) => h.name,
          columns: [
            Col('Date', (h) => textCell(formatDate(h.date)), flex: 12, sort: (h) => h.date),
            Col('Day', (h) => textCell(weekdayName(h.date)), flex: 10),
            Col('Occasion', (h) => textCell(h.name), flex: 20, sort: (h) => h.name),
          ],
        ),
      ],
    );
  }

  Widget _publicHolidaysTab(AppState state) {
    const dayNames = {
      1: 'Monday',
      2: 'Tuesday',
      3: 'Wednesday',
      4: 'Thursday',
      5: 'Friday',
      6: 'Saturday',
      7: 'Sunday',
    };
    return AppTable<Holiday>(
      title: 'Public / company holidays',
      note: 'Applies to all employees; not an individual leave balance',
      rows: state.holidays,
      minWidth: 760,
      searchText: (h) => h.name,
      columns: [
        Col('Date', (h) => textCell(formatDate(h.date)), flex: 10, sort: (h) => h.date),
        Col('Day', (h) => textCell(dayNames[h.date.weekday]!), flex: 10),
        Col('Occasion', (h) => textCell(h.name), flex: 20, sort: (h) => h.name),
        Col(
          'Actions',
          (h) => SmallButton(
            'Delete',
            () => confirmDialog(
              context,
              title: 'Delete public holiday?',
              message: '${h.name} on ${formatDate(h.date)} will be removed from the company calendar.',
              confirmLabel: 'Delete',
              danger: true,
              onConfirm: () async {
                final error = await state.removeHoliday(h);
                toast(error ?? 'Public holiday removed');
              },
            ),
            danger: true,
          ),
          flex: 8,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return PageBody(
      title: 'Holidays',
      subtitle: 'Manage company-wide holidays and view the holiday calendar. Daily permissions are handled in the separate Daily Permissions section.',
      actions: [
        OutlinedButton.icon(
          onPressed: state.loading ? null : state.load,
          icon: const Icon(Icons.refresh, size: 18),
          label: const Text('Refresh'),
        ),
        if (_tab == 0)
          FilledButton.icon(
            onPressed: () => _addHoliday(state),
            icon: const Icon(Icons.event_available_outlined, size: 18),
            label: const Text('Add public holiday'),
          ),
      ],
      children: [
        if (state.leaveError != null)
          AppCard(
            child: Text(
              'Holiday data could not be loaded: ${state.leaveError}',
              style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600),
            ),
          ),
        PageTabs(
          labels: const ['Public holidays', 'Holiday calendar'],
          selected: _tab,
          onSelect: (i) => setState(() => _tab = i),
        ),
        if (_tab == 0) ...[
          StatGrid([
            StatData('Company holidays', '${state.holidays.length}', 'All dates in the calendar', AppColors.success),
            StatData('Upcoming holidays', '${state.holidays.where((h) => !h.date.isBefore(state.today)).length}', 'Today and future dates', AppColors.secondary),
          ]),
          _publicHolidaysTab(state),
        ] else
          _calendarTab(state),
      ],
    );
  }
}
