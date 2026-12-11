import '../../core/utils/date_time_utils.dart';

class AttendanceRecord {
  AttendanceRecord(
    this.name,
    this.checkIn,
    this.checkOut,
    this.hours,
    this.late,
    this.status, {
    this.dbId,
    this.employeeId,
    this.date,
    this.checkInAt,
    this.checkOutAt,
    this.lateMinutes = 0,
    this.inDistanceM,
    this.inVerified = false,
    this.adjusted = false,
    this.source = 'Web check-in',
  });

  final String name;
  String checkIn;
  String checkOut;
  String hours;
  String late;
  String status;

  /// Set for rows that come from the database. Locally-created rows leave these null.
  final String? dbId;
  final String? employeeId;
  final DateTime? date;
  DateTime? checkInAt;
  DateTime? checkOutAt;
  int lateMinutes;
  int? inDistanceM;
  bool inVerified;
  bool adjusted;
  String source;

  /// Time between check-in and check-out, or null while the person is still in.
  Duration? get worked =>
      checkInAt != null && checkOutAt != null ? checkOutAt!.difference(checkInAt!) : null;

  /// Refresh the display strings from the real timestamps.
  void recalc() {
    checkIn = formatTime(checkInAt);
    checkOut = formatTime(checkOutAt);
    hours = formatDuration(worked);
    late = lateMinutes > 0 ? '${lateMinutes}m' : '-';
  }
}

/// One employee's attendance for a month (used by the monthly report).
class AttendanceSummary {
  const AttendanceSummary(
    this.name,
    this.id,
    this.department,
    this.workingDays,
    this.present,
    this.lateDays,
    this.absent,
    this.onLeave,
    this.hours,
  );

  final String name;
  final String id;
  final String department;
  final int workingDays;
  final int present;
  final int lateDays;
  final int absent;
  final int onLeave;
  final Duration hours;

  /// Share of expected working days the person attended, or null when none were expected.
  double? get rate => workingDays == 0 ? null : present / workingDays;
}

/// Company-wide attendance rules and the office location (attendance_settings row).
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
    this.trackingStart,
    this.weekendDays = const {DateTime.friday, DateTime.saturday},
  });

  AttendanceSettings copyWith({
    int? startMinutes,
    int? graceMinutes,
    double? workHours,
    String? officeName,
    double? officeLat,
    double? officeLng,
    int? radiusM,
    bool? gpsRequired,
    DateTime? trackingStart,
    Set<int>? weekendDays,
  }) => AttendanceSettings(
        startMinutes: startMinutes ?? this.startMinutes,
        graceMinutes: graceMinutes ?? this.graceMinutes,
        workHours: workHours ?? this.workHours,
        officeName: officeName ?? this.officeName,
        officeLat: officeLat ?? this.officeLat,
        officeLng: officeLng ?? this.officeLng,
        radiusM: radiusM ?? this.radiusM,
        gpsRequired: gpsRequired ?? this.gpsRequired,
        trackingStart: trackingStart ?? this.trackingStart,
        weekendDays: weekendDays ?? this.weekendDays,
      );

  /// Official start of the work day, in minutes after midnight (09:00 = 540).
  final int startMinutes;
  final int graceMinutes;
  final double workHours;
  final String officeName;
  final double? officeLat;
  final double? officeLng;
  final int radiusM;
  final bool gpsRequired;

  /// First day that counts for absences. Days before it are never shown as Absent.
  final DateTime? trackingStart;

  /// ISO weekday numbers (1 = Monday .. 7 = Sunday) treated as weekend.
  final Set<int> weekendDays;

  /// True once the office coordinates have been filled in.
  bool get hasOffice => officeLat != null && officeLng != null;

  /// Minutes after the official start for a check-in at [t], or 0 when on time
  /// (within the grace period). Anything above 0 counts as Late.
  int lateMinutesFor(DateTime t) {
    final start = DateTime(t.year, t.month, t.day, startMinutes ~/ 60, startMinutes % 60);
    final minutes = t.difference(start).inMinutes;
    return minutes > graceMinutes ? minutes : 0;
  }
}
