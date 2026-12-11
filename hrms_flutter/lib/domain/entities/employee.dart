import 'dart:typed_data';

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
    this.role = 'employee',
    this.dbId,
    this.phone = '',
    this.departmentId,
    this.photoPath,
    this.photoUrl,
    this.photoBytes,
    String? email,
  }) : _email = email;

  String id;
  String name;
  String department;
  String position;
  String status;
  String payStatus;
  String role;
  String phone;
  String? dbId;
  String? departmentId;
  String? _email;

  /// Storage path of the profile picture (saved in the employees.photo_url column).
  String? photoPath;

  /// Signed URL resolved from [photoPath] for display.
  String? photoUrl;

  /// Picked picture kept in memory when the app runs without a backend.
  Uint8List? photoBytes;

  DateTime hired;
  double basic;
  double bonus;
  double deductions;
  double overtime;

  double get net => basic + bonus + overtime - deductions;

  String get email =>
      _email ?? '${name.toLowerCase().replaceAll(' ', '.')}@company.com';

  set email(String value) => _email = value;

  String get storageKey => dbId ?? id;
}
