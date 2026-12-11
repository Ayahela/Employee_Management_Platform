import 'package:flutter/widgets.dart';

import 'models.dart';

/// In-memory sample data. Replace with repositories backed by your API.
class AppState extends ChangeNotifier {
  /// Fixed "today" so the sample data stays consistent.
  final DateTime today = DateTime(2026, 11, 26);

  /// Apply a change and rebuild listeners.
  void update(VoidCallback change) {
    change();
    notifyListeners();
  }

  final List<Employee> employees = [
    _e('EMP-1042', 'Mariam Adel', 'Engineering', 'Senior Flutter Developer', DateTime(2022, 3, 14), 5400, 600, 180, 220),
    _e('EMP-1057', 'Daniel Okafor', 'Sales', 'Account Executive', DateTime(2023, 1, 9), 4100, 950, 210, 0, pay: 'Pending'),
    _e('EMP-1063', 'Salma Fathy', 'Operations', 'Procurement Specialist', DateTime(2021, 7, 5), 3600, 200, 140, 160),
    _e('EMP-1071', 'Liam Carter', 'Engineering', 'Backend Engineer', DateTime(2024, 2, 18), 4900, 300, 170, 310, pay: 'Pending'),
    _e('EMP-1088', 'Chloe Martin', 'Marketing', 'Content Lead', DateTime(2020, 11, 23), 4300, 400, 190, 0),
    _e('EMP-1094', 'Ahmed Samir', 'Customer Support', 'Support Team Lead', DateTime(2022, 9, 1), 3300, 250, 120, 240),
    _e('EMP-1102', 'Farah Zaki', 'Finance', 'Financial Analyst', DateTime(2023, 5, 21), 4500, 350, 175, 90),
    _e('EMP-1110', 'Priya Nair', 'Engineering', 'QA Engineer', DateTime(2025, 6, 2), 3900, 150, 130, 120, pay: 'Pending'),
    _e('EMP-1125', 'Marco Rossi', 'Operations', 'Logistics Coordinator', DateTime(2019, 4, 15), 3200, 0, 110, 0, status: 'Inactive'),
    _e('EMP-1133', 'Rana Sherif', 'Human Resources', 'Recruiter', DateTime(2024, 8, 11), 3500, 300, 125, 0),
    _e('EMP-1140', 'Hana Suzuki', 'Sales', 'Sales Representative', DateTime(2026, 11, 2), 3100, 0, 95, 0, pay: 'Pending'),
    _e('EMP-1141', 'Youssef Gamal', 'Design', 'Product Designer', DateTime(2026, 11, 9), 4000, 0, 150, 0),
  ];

  static Employee _e(String id, String name, String dept, String job, DateTime hired,
          double basic, double bonus, double ded, double ot,
          {String status = 'Active', String pay = 'Paid'}) =>
      Employee(
          id: id, name: name, department: dept, position: job, hired: hired, basic: basic,
          bonus: bonus, deductions: ded, overtime: ot, status: status, payStatus: pay);

  final List<Department> departments = [
    Department('Engineering', 'Omar Farouk', 82, 'Builds and runs the product platform.', ['Mariam Adel', 'Liam Carter', 'Priya Nair']),
    Department('Sales', 'Sofia Marquez', 46, 'New business, renewals and partnerships.', ['Daniel Okafor', 'Hana Suzuki', 'Tarek Nabil']),
    Department('Operations', 'Yusuf Demir', 38, 'Facilities, procurement and delivery.', ['Salma Fathy', 'Marco Rossi', 'Aisha Bello']),
    Department('Customer Support', 'Grace Kim', 28, 'Helps customers across chat, email and phone.', ['Ahmed Samir', 'Elena Petrova', 'Noah Brooks']),
    Department('Marketing', 'Layla Haddad', 24, 'Brand, demand generation and events.', ['Chloe Martin', 'Ravi Shah', 'Dina Wagdy']),
    Department('Finance', 'Jonas Weber', 14, 'Accounting, payroll and planning.', ['Farah Zaki', 'Lucas Silva', 'Mei Chen']),
    Department('Human Resources', 'Nadia Hassan', 12, 'Hiring, people operations and culture.', ['Rana Sherif', 'Ethan Cole', 'Amira Lotfy']),
    Department('Design', 'Isabella Novak', 4, 'Product design and research.', ['Youssef Gamal', 'Ines Duarte', 'Sam Patel']),
  ];

  List<String> get departmentNames => [for (final d in departments) d.name];

  final List<LeaveRequest> leaves = [
    LeaveRequest('Daniel Okafor', 'Sales', 'Annual', DateTime(2026, 12, 6), DateTime(2026, 12, 10), DateTime(2026, 11, 22), 'Family visit abroad.'),
    LeaveRequest('Priya Nair', 'Engineering', 'Sick', DateTime(2026, 11, 26), DateTime(2026, 11, 29), DateTime(2026, 11, 26), 'Flu. Medical note attached.'),
    LeaveRequest('Ahmed Samir', 'Customer Support', 'Emergency', DateTime(2026, 11, 29), DateTime(2026, 11, 29), DateTime(2026, 11, 25), 'Urgent family matter.'),
    LeaveRequest('Chloe Martin', 'Marketing', 'Annual', DateTime(2026, 12, 20), DateTime(2026, 12, 31), DateTime(2026, 11, 18), 'Year-end holiday.', 'Approved'),
    LeaveRequest('Salma Fathy', 'Operations', 'Unpaid', DateTime(2026, 12, 1), DateTime(2026, 12, 3), DateTime(2026, 11, 15), 'Personal travel.', 'Rejected'),
    LeaveRequest('Liam Carter', 'Engineering', 'Annual', DateTime(2026, 11, 24), DateTime(2026, 11, 26), DateTime(2026, 11, 10), 'Short break.', 'Approved'),
  ];

  /// Remaining annual, sick and emergency days per employee id.
  final Map<String, List<int>> balances = {};
  List<int> balanceOf(Employee e) => balances[e.id] ?? const [14, 9, 4];

  final List<AttendanceRecord> attendance = [
    AttendanceRecord('Mariam Adel', '08:56', '17:12', '8h 16m', '-', 'Present'),
    AttendanceRecord('Daniel Okafor', '09:24', '17:40', '8h 16m', '24m', 'Late'),
    AttendanceRecord('Salma Fathy', '08:48', '17:01', '8h 13m', '-', 'Present'),
    AttendanceRecord('Liam Carter', '-', '-', '-', '-', 'On leave'),
    AttendanceRecord('Chloe Martin', '09:02', '17:15', '8h 13m', '-', 'Present'),
    AttendanceRecord('Ahmed Samir', '-', '-', '-', '-', 'Absent'),
    AttendanceRecord('Farah Zaki', '09:37', '18:05', '8h 28m', '37m', 'Late'),
    AttendanceRecord('Priya Nair', '-', '-', '-', '-', 'On leave'),
    AttendanceRecord('Rana Sherif', '08:41', '16:55', '8h 14m', '-', 'Present'),
    AttendanceRecord('Hana Suzuki', '08:59', '17:03', '8h 04m', '-', 'Present'),
  ];

  final List<DocumentRecord> documents = [
    DocumentRecord('Mariam Adel', 'Employment contract', DateTime(2025, 3, 14), DateTime(2027, 3, 13), 'Valid'),
    DocumentRecord('Daniel Okafor', 'Employment contract', DateTime(2025, 1, 9), DateTime(2026, 12, 8), 'Expiring'),
    DocumentRecord('Salma Fathy', 'National ID copy', DateTime(2021, 7, 5), DateTime(2026, 12, 19), 'Expiring'),
    DocumentRecord('Liam Carter', 'Non-disclosure agreement', DateTime(2024, 2, 18), null, 'Valid'),
    DocumentRecord('Chloe Martin', 'Employment contract', DateTime(2025, 11, 23), DateTime(2026, 11, 22), 'Expired'),
    DocumentRecord('Ahmed Samir', 'Training certificate', DateTime(2024, 9, 2), DateTime(2027, 9, 1), 'Valid'),
    DocumentRecord('Farah Zaki', 'Employment contract', DateTime(2025, 5, 21), DateTime(2027, 5, 20), 'Valid'),
    DocumentRecord('Priya Nair', 'Probation agreement', DateTime(2025, 6, 2), DateTime(2025, 12, 2), 'Expired'),
    DocumentRecord('Rana Sherif', 'Employment contract', DateTime(2025, 8, 11), DateTime(2026, 12, 15), 'Expiring'),
  ];

  final List<Announcement> announcements = [
    Announcement('Year-end performance reviews', 'Self-assessments are due by 10 December.', 'All employees', DateTime(2026, 11, 24), 'Published'),
    Announcement('Office maintenance', 'The second floor is closed on Saturday.', 'Operations', DateTime(2026, 11, 28), 'Scheduled'),
    Announcement('Sales kickoff 2027', 'Agenda and travel details to follow.', 'Sales', DateTime(2026, 12, 14), 'Draft'),
  ];

  final List<AppNotification> notifications = [
    AppNotification('Leave', 'Daniel Okafor requested annual leave', '4 days ago', '/leave'),
    AppNotification('Attendance', '11 employees arrived late today', 'Today, 09:45', '/attendance'),
    AppNotification('Contract', "Chloe Martin's contract has expired", '4 days ago', '/documents'),
    AppNotification('Contract', "Daniel Okafor's contract ends in 12 days", 'Today', '/documents'),
    AppNotification('Announcement', 'Year-end performance reviews are open', '2 days ago', '/notifications'),
    AppNotification('Leave', 'Priya Nair requested sick leave', 'Today, 07:30', '/leave', true),
    AppNotification('Attendance', 'Ahmed Samir has not checked in', 'Today, 10:00', '/attendance', true),
  ];

  int get unread => notifications.where((n) => !n.read).length;
  int get pendingLeaves => leaves.where((l) => l.status == 'Pending').length;

  final List<Vacancy> vacancies = [
    Vacancy('Flutter Developer', 'Engineering', 2),
    Vacancy('Backend Engineer', 'Engineering', 1),
    Vacancy('Account Executive', 'Sales', 2),
    Vacancy('UX Researcher', 'Design', 1),
    Vacancy('Support Agent', 'Customer Support', 3),
    Vacancy('HR Coordinator', 'Human Resources', 1),
  ];

  static const stages = ['Applied', 'Under Review', 'Interview', 'Accepted', 'Rejected'];

  final List<Candidate> candidates = [
    Candidate('Nour Ibrahim', 'Flutter Developer', '18 Nov', 'Applied'),
    Candidate('Peter Walsh', 'Account Executive', '20 Nov', 'Applied'),
    Candidate('Lina Haddad', 'UX Researcher', '21 Nov', 'Applied'),
    Candidate('Kofi Mensah', 'Backend Engineer', '12 Nov', 'Under Review'),
    Candidate('Sara Lindqvist', 'Support Agent', '14 Nov', 'Under Review'),
    Candidate('Hassan Ali', 'Flutter Developer', '05 Nov', 'Interview'),
    Candidate('Julia Santos', 'HR Coordinator', '08 Nov', 'Interview'),
    Candidate('Mina Youssef', 'Support Agent', '28 Oct', 'Accepted'),
    Candidate('Tom Becker', 'Account Executive', '30 Oct', 'Rejected'),
  ];

  /// Performance score (out of 5) per employee id.
  final Map<String, double> scores = {
    'EMP-1042': 4.6, 'EMP-1057': 4.4, 'EMP-1063': 3.8, 'EMP-1071': 4.1, 'EMP-1088': 4.7, 'EMP-1094': 2.7,
    'EMP-1102': 4.2, 'EMP-1110': 3.9, 'EMP-1125': 2.5, 'EMP-1133': 4.0, 'EMP-1140': 3.5, 'EMP-1141': 3.6,
  };

  static const modules = [
    'Dashboard', 'Employees', 'Departments', 'Attendance', 'Leave Management', 'Payroll & Salaries',
    'Recruitment', 'Performance', 'Documents & Contracts', 'Notifications', 'Reports & Analytics',
    'User Roles & Permissions', 'Settings',
  ];
  static const actions = ['View', 'Create', 'Edit', 'Delete', 'Approve'];

  final List<AppRole> roles = [
    AppRole('Super Admin', 'Full system access', 2),
    AppRole('HR Manager', 'All HR management modules', 5),
    AppRole('Department Manager', 'Employees and operations in own department', 8),
    AppRole('Employee', 'Own information, attendance, leave and payslips', 233),
  ];

  final Map<String, List<List<bool>>> _permissions = {};

  List<List<bool>> permissionsFor(String role) =>
      _permissions.putIfAbsent(role, () => _defaults(role));

  void resetPermissions(String role) => update(() => _permissions.remove(role));

  static List<List<bool>> _defaults(String role) => List.generate(modules.length, (m) {
        List<bool> row(bool v, [bool c = false, bool e = false, bool d = false, bool a = false]) => [v, c, e, d, a];
        switch (role) {
          case 'Super Admin':
            return row(true, true, true, true, true);
          case 'HR Manager':
            return m >= 11 ? row(true) : row(true, true, true, true, true);
          case 'Department Manager':
            if (m == 3 || m == 4) return row(true, m == 4, false, false, true);
            if (m == 7) return row(true, true, true, false, true);
            return row(m == 0 || m == 1 || m == 9);
          case 'Employee':
            if (m == 1) return row(true, false, true);
            return row(const [0, 3, 4, 5, 9].contains(m), m == 4);
          default:
            return row(false);
        }
      });
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
