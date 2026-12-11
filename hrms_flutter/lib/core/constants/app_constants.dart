class AppConstants {
  const AppConstants._();

  static const int maxLeaveRequestsPerWeek = 2;

  static const List<String> leaveTypes = [
    'Annual',
    'Sick',
    'Emergency',
    'Unpaid',
  ];

  static const List<String> leaveReasonCategories = [
    'Flu / Fever',
    'Medical appointment',
    'Surgery / Hospitalization',
    'Injury / Recovery',
    'Family matter',
    'Personal travel',
    'Rest / Vacation',
    'Urgent errand',
    'Other',
  ];

  static const List<String> documentTypes = [
    'Employment contract',
    'National ID copy',
    'Non-disclosure agreement',
    'Training certificate',
    'Probation agreement',
  ];

  static const List<String> recruitmentStages = [
    'Applied',
    'Under Review',
    'Interview',
    'Accepted',
    'Rejected',
  ];

  static const List<String> permissionModules = [
    'Dashboard',
    'Employees',
    'Departments',
    'Attendance',
    'Holiday Requests',
    'Daily Permissions',
    'Payroll & Salaries',
    'Recruitment',
    'Performance',
    'Documents & Contracts',
    'Notifications',
    'Reports & Analytics',
    'User Roles & Permissions',
    'Settings',
  ];

  static const List<String> permissionActions = [
    'View',
    'Create',
    'Edit',
    'Delete',
    'Approve',
  ];

}
