import '../../core/utils/date_time_utils.dart';

class LeaveRequest {
  LeaveRequest(
    this.name,
    this.department,
    this.type,
    this.from,
    this.to,
    this.requested,
    this.reason, [
    this.status = 'Pending',
    this.dbId,
    this.employeeId,
    this.storedDays,
  ]);

  final String name;
  final String department;
  final String type;
  final String reason;
  final DateTime from;
  final DateTime to;
  final DateTime requested;
  String status;

  /// Set for rows that come from the database.
  final String? dbId;
  final String? employeeId;

  /// Days counted when the request was made. Kept so later holiday changes do not alter old requests.
  int? storedDays;

  int daysWithHolidays(
    Set<String> holidayKeys, {
    Set<int> weekendDays = const {DateTime.friday, DateTime.saturday},
  }) =>
      storedDays ??
      workingDaysBetween(
        from,
        to,
        holidayKeys: holidayKeys,
        weekendDays: weekendDays,
      );
}

/// A company holiday (company_holidays row).
class Holiday {
  Holiday(this.date, this.name, {this.dbId});

  final DateTime date;
  final String name;
  final String? dbId;
}

/// Working days between two dates. The weekend is Friday and Saturday,
/// and company holidays in [holidayKeys] (yyyy-mm-dd) do not count.
int workingDaysBetween(
  DateTime from,
  DateTime to, {
  Set<String> holidayKeys = const {},
  Set<int> weekendDays = const {DateTime.friday, DateTime.saturday},
}) {
  var count = 0;
  for (var d = DateTime.utc(from.year, from.month, from.day);
      !d.isAfter(DateTime.utc(to.year, to.month, to.day));
      d = d.add(const Duration(days: 1))) {
    if (!weekendDays.contains(d.weekday) &&
        !holidayKeys.contains(isoDate(d))) {
      count++;
    }
  }
  return count;
}
