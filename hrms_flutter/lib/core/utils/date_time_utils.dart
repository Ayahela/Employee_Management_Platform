const List<String> _shortMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const List<String> _fullMonths = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

const List<String> _weekdays = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

String formatDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_shortMonths[d.month - 1]} ${d.year}';

/// Example: "Saturday"
String weekdayName(DateTime d) => _weekdays[d.weekday - 1];

/// Example: "December 2026"
String monthName(DateTime d) => '${_fullMonths[d.month - 1]} ${d.year}';

/// Converts minutes after midnight (e.g. 540) to "09:00".
String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

String isoDate(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// "09:05" in local time, or "-" when null.
String formatTime(DateTime? t) => t == null
    ? '-'
    : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// "8h 16m" for a duration, or "-" when null or negative.
String formatDuration(Duration? d) {
  if (d == null || d.isNegative) return '-';
  final h = d.inHours;
  final m = d.inMinutes % 60;
  return '${h}h ${m.toString().padLeft(2, '0')}m';
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

const List<int> sundayFirstWeekdays = [
  DateTime.sunday,
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
];

String weekdayNameFromNumber(int weekday) => _weekdays[(weekday - 1).clamp(0, 6)];

String formatWeekendNames(Set<int> weekendDays) {
  if (weekendDays.isEmpty) return 'None';
  final ordered = [
    for (final d in sundayFirstWeekdays)
      if (weekendDays.contains(d)) weekdayNameFromNumber(d),
  ];
  return ordered.join(', ');
}
