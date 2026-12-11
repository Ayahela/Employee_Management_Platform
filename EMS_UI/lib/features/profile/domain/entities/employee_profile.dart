class Profile {
  final String employeeCode;
  final String jobTitle;
  final bool isActive;
  final String hireDate;
  final String department;
  final String departmentManager;
  final String reportingManager;
  final int teamSize;
  final String contractType;
  final String contractExpiry;
  final String phone;

  const Profile({
    required this.employeeCode,
    required this.jobTitle,
    required this.isActive,
    required this.hireDate,
    required this.department,
    required this.departmentManager,
    required this.reportingManager,
    required this.teamSize,
    required this.contractType,
    required this.contractExpiry,
    required this.phone,
  });
}
