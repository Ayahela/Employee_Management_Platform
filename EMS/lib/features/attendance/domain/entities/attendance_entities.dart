class AttendanceDay {
  AttendanceDay({
    required this.id,
    required this.date,
    required this.status,
    required this.lateMinutes,
    this.checkIn,
    this.checkOut,
  });

  final int id;
  final String date;
  final String status;
  final int lateMinutes;
  final String? checkIn;
  final String? checkOut;

  int get workedMinutes {
    final start = _minutes(checkIn);
    final end = _minutes(checkOut);
    return start == null || end == null || end < start ? 0 : end - start;
  }

  static int? _minutes(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    return hour * 60 + minute;
  }
}

class MonthSummary {
  const MonthSummary(this.present, this.absent, this.holidays, {this.late = 0});
  final int present;
  final int absent;
  final int holidays;
  final int late;
}

/// Company-wide attendance & GPS rules stored by HR in the `settings` table.
class AttendanceSettings {
  const AttendanceSettings({
    this.startMinutes = 9 * 60,
    this.graceMinutes = 15,
    this.workHours = 8,
    this.officeName = 'Head office',
    this.officeLat,
    this.officeLng,
    this.radiusM = 200,
    this.gpsRequired = true,
    this.weekendDays = const {DateTime.friday, DateTime.saturday},
  });

  final int startMinutes;
  final int graceMinutes;
  final double workHours;
  final String officeName;
  final double? officeLat;
  final double? officeLng;
  final int radiusM;
  final bool gpsRequired;
  final Set<int> weekendDays;

  bool get hasOffice => officeLat != null && officeLng != null;

  int lateMinutesFor(DateTime t) {
    final start = DateTime(t.year, t.month, t.day, startMinutes ~/ 60, startMinutes % 60);
    final minutes = t.difference(start).inMinutes;
    return minutes > graceMinutes ? minutes : 0;
  }
}
