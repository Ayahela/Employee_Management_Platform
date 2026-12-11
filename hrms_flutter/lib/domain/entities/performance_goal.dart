class PerformanceGoal {
  const PerformanceGoal({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.title,
    required this.description,
    required this.progress,
    required this.status,
    this.targetDate,
    this.createdAt,
  });

  final String id;
  final String employeeId;
  final String employeeName;
  final String title;
  final String description;
  final int progress;
  final String status;
  final DateTime? targetDate;
  final DateTime? createdAt;
}
