const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

String weekdayName(DateTime d) => _weekdays[d.weekday - 1];
String monthName(int month) => _months[month - 1];
String two(int n) => n.toString().padLeft(2, '0');

/// 2026-12-05
String isoDate(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

/// 2026-12
String periodOf(DateTime d) => '${d.year}-${two(d.month)}';

/// 14:05
String hhmm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';

/// Saturday, 5 December 2026
String fullDate(DateTime d) => '${weekdayName(d)}, ${d.day} ${monthName(d.month)} ${d.year}';

/// 05/12/2026
String slashDate(DateTime d) => '${two(d.day)}/${two(d.month)}/${d.year}';

/// Minutes since midnight for a value like 09:15, or null.
int? minutesOf(String? t) {
  if (t == null) return null;
  final p = t.split(':');
  if (p.length < 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  return h == null || m == null ? null : h * 60 + m;
}

/// 13:15 becomes 01:15 PM
String to12h(String? t) {
  final m = minutesOf(t);
  if (m == null) return '--:--';
  final h = m ~/ 60;
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  return '${two(hour12)}:${two(m % 60)} ${h >= 12 ? 'PM' : 'AM'}';
}

/// 225 minutes becomes 03:45
String clock(int minutes) => '${two(minutes ~/ 60)}:${two(minutes % 60)}';

/// Working days between two dates. The weekend is Friday and Saturday.
int workingDays(DateTime from, DateTime to) {
  var count = 0;
  for (var d = DateTime.utc(from.year, from.month, from.day);
      !d.isAfter(DateTime.utc(to.year, to.month, to.day));
      d = d.add(const Duration(days: 1))) {
    if (d.weekday != DateTime.friday && d.weekday != DateTime.saturday) count++;
  }
  return count;
}

String money(num value, String currency) => '${value.toStringAsFixed(0)} $currency';
