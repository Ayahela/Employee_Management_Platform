class Employee {
  Employee({
    required this.id,
    required this.name,
    required this.department,
    required this.position,
    required this.hired,
    required this.basic,
    this.status = 'Active',
    this.bonus = 0,
    this.deductions = 0,
    this.overtime = 0,
    this.payStatus = 'Paid',
  });

  String id, name, department, position, status, payStatus;
  DateTime hired;
  double basic, bonus, deductions, overtime;

  double get net => basic + bonus + overtime - deductions;
  String get email => '${name.toLowerCase().replaceAll(' ', '.')}@company.com';
}

class Department {
  Department(this.name, this.manager, this.count, this.description, this.team);
  String name, manager, description;
  int count;
  List<String> team;
}

class LeaveRequest {
  LeaveRequest(this.name, this.department, this.type, this.from, this.to,
      this.requested, this.reason,
      [this.status = 'Pending']);
  final String name, department, type, reason;
  final DateTime from, to, requested;
  String status;

  int get days => workingDays(from, to);
}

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

class Candidate {
  Candidate(this.name, this.position, this.applied, this.stage);
  final String name, position, applied;
  String stage;
}

class DocumentRecord {
  DocumentRecord(this.employee, this.type, this.uploaded, this.expires, this.status);
  final String employee, type, status;
  final DateTime uploaded;
  final DateTime? expires;
}

class Announcement {
  Announcement(this.title, this.body, this.audience, this.date, this.status);
  final String title, body, audience;
  final DateTime date;
  String status;
}

class Vacancy {
  Vacancy(this.title, this.department, this.openings, [this.status = 'Active']);
  String title, department, status;
  int openings;
}

class AppRole {
  AppRole(this.name, this.description, this.users);
  String name, description;
  int users;
}

class AttendanceRecord {
  AttendanceRecord(this.name, this.checkIn, this.checkOut, this.hours, this.late, this.status);
  final String name;
  String checkIn, checkOut, hours, late, status;
}

class AppNotification {
  AppNotification(this.category, this.message, this.when, this.route, [this.read = false]);
  final String category, message, when, route;
  bool read;
}
