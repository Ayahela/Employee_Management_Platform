class PerformanceGoalItem {
  final int id;
  final String title;
  final String description;
  final String status;
  final int progress;
  final String? targetDate;
  const PerformanceGoalItem({required this.id, required this.title, required this.description, required this.status, required this.progress, this.targetDate});
}

class PerformanceEvaluationItem {
  final int id;
  final String periodType;
  final String periodLabel;
  final double? score;
  final String status;
  final String summary;
  final String? evaluatedAt;
  final String createdAt;
  const PerformanceEvaluationItem({required this.id, required this.periodType, required this.periodLabel, required this.score, required this.status, required this.summary, required this.evaluatedAt, required this.createdAt});
}

class PerformanceRatingItem {
  final int evaluationId;
  final String criterion;
  final double score;
  const PerformanceRatingItem({required this.evaluationId, required this.criterion, required this.score});
}

class PerformanceFeedbackItem {
  final int id;
  final String manager;
  final String feedback;
  final String createdAt;
  const PerformanceFeedbackItem({required this.id, required this.manager, required this.feedback, required this.createdAt});
}

class ImprovementPlanItem {
  final int id;
  final String title;
  final String steps;
  final String status;
  final String? startDate;
  final String? endDate;
  final int? progress;
  final String? latestNote;
  const ImprovementPlanItem({required this.id, required this.title, required this.steps, required this.status, required this.startDate, required this.endDate, required this.progress, required this.latestNote});
}

class EvaluationScheduleItem {
  final String periodLabel;
  final DateTime date;
  final String status;
  const EvaluationScheduleItem({required this.periodLabel, required this.date, required this.status});
}

class PerformanceOverview {
  final List<PerformanceGoalItem> goals;
  final List<PerformanceEvaluationItem> evaluations;
  final List<PerformanceRatingItem> ratings;
  final List<PerformanceFeedbackItem> feedback;
  final List<ImprovementPlanItem> plans;
  final List<EvaluationScheduleItem> upcomingDates;
  const PerformanceOverview({required this.goals, required this.evaluations, required this.ratings, required this.feedback, required this.plans, required this.upcomingDates});
}
