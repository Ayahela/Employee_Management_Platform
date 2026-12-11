class PerformanceReview {
  const PerformanceReview({
    required this.id, required this.employeeId, required this.employeeName,
    required this.cycle, required this.performance, required this.performanceScore,
    required this.rating, required this.goals, required this.managerFeedback,
    required this.improvementPlan, required this.reviewedAt,
  });
  final String id, employeeId, employeeName, cycle, performance, goals, managerFeedback, improvementPlan;
  final double performanceScore, rating;
  final DateTime reviewedAt;

  factory PerformanceReview.fromRow(Map<String, dynamic> row, String employeeName) => PerformanceReview(
    id: row['id'] as String, employeeId: row['employee_id'] as String, employeeName: employeeName,
    cycle: row['cycle'] as String, performance: row['performance'] as String,
    performanceScore: (row['performance_score'] as num).toDouble(),
    rating: (row['rating'] as num).toDouble(), goals: (row['goals'] as String?) ?? '',
    managerFeedback: (row['manager_feedback'] as String?) ?? '',
    improvementPlan: (row['improvement_plan'] as String?) ?? '',
    reviewedAt: DateTime.parse(row['reviewed_at'] as String).toLocal(),
  );
}
