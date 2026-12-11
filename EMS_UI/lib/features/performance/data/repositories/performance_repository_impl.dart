import 'package:ems/core/network/ems_db.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/performance/domain/entities/performance_overview.dart';
import 'package:ems/features/performance/domain/repositories/performance_repository.dart';

class PerformanceRepositoryImpl implements PerformanceRepository {
  PerformanceRepositoryImpl(this._db);

  final EmsDb _db;

  @override
  Future<PerformanceOverview> load() async {
    final results = await Future.wait([
      _db.query(
        '''SELECT goal_id, title, description, target_date, progress, status
           FROM performance_goals WHERE user_id = ?
           ORDER BY CASE WHEN target_date IS NULL THEN 1 ELSE 0 END, target_date, goal_id DESC''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT evaluation_id, period_type, period_label, overall_score, status,
                  summary, evaluated_at, created_at
           FROM performance_evaluations WHERE user_id = ?
           ORDER BY COALESCE(evaluated_at, created_at) DESC, evaluation_id DESC''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT r.evaluation_id, r.criterion, r.score
           FROM performance_ratings r
           INNER JOIN performance_evaluations e ON e.evaluation_id = r.evaluation_id
           WHERE e.user_id = ?
           ORDER BY e.created_at DESC, r.rating_id''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT f.feedback_id, f.feedback, f.created_at,
                  COALESCE(u.full_name, 'Manager') AS manager_name
           FROM manager_feedback f
           LEFT JOIN users u ON u.user_id = f.manager_id
           WHERE f.user_id = ? ORDER BY f.created_at DESC, f.feedback_id DESC''',
        [Session.userId],
      ),
      _db.query(
        '''SELECT plan_id, title, action_steps, start_date, end_date, status
           FROM improvement_plans WHERE user_id = ?
           ORDER BY COALESCE(start_date, created_at) DESC, plan_id DESC''',
        [Session.userId],
      ),
    ]);

    final goalRows = results[0] as List<Map<String, dynamic>>;
    final evaluationRows = results[1] as List<Map<String, dynamic>>;
    final ratingRows = results[2] as List<Map<String, dynamic>>;
    final feedbackRows = results[3] as List<Map<String, dynamic>>;
    final planRows = results[4] as List<Map<String, dynamic>>;

    // These two tables are created by the included SQL migration. Keep the existing
    // evaluations/plans usable even before that one-time migration is applied.
    List<Map<String, dynamic>> scheduleRows = [];
    List<Map<String, dynamic>> progressRows = [];
    try {
      scheduleRows = await _db.query(
        '''SELECT period_label, scheduled_date, status
           FROM performance_evaluation_schedules
           WHERE user_id = ? AND lower(status) NOT IN ('cancelled', 'completed')
             AND date(scheduled_date) >= date('now')
           ORDER BY date(scheduled_date)''',
        [Session.userId],
      );
    } catch (_) {
      scheduleRows = [];
    }
    try {
      progressRows = await _db.query(
        '''SELECT update_id, plan_id, progress, note, created_at
           FROM improvement_plan_updates WHERE user_id = ?
           ORDER BY created_at DESC, update_id DESC''',
        [Session.userId],
      );
    } catch (_) {
      progressRows = [];
    }

    final latestProgress = <int, Map<String, dynamic>>{};
    for (final row in progressRows) {
      final id = (row['plan_id'] as num?)?.toInt();
      if (id != null) latestProgress.putIfAbsent(id, () => row);
    }

    return PerformanceOverview(
      goals: [
        for (final row in goalRows)
          PerformanceGoalItem(
            id: (row['goal_id'] as num?)?.toInt() ?? 0,
            title: '${row['title'] ?? ''}',
            description: '${row['description'] ?? ''}',
            status: '${row['status'] ?? 'not_started'}',
            progress: ((row['progress'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
            targetDate: row['target_date']?.toString(),
          ),
      ],
      evaluations: [
        for (final row in evaluationRows)
          PerformanceEvaluationItem(
            id: (row['evaluation_id'] as num?)?.toInt() ?? 0,
            periodType: '${row['period_type'] ?? ''}',
            periodLabel: '${row['period_label'] ?? ''}',
            score: (row['overall_score'] as num?)?.toDouble(),
            status: '${row['status'] ?? ''}',
            summary: '${row['summary'] ?? ''}',
            evaluatedAt: row['evaluated_at']?.toString(),
            createdAt: '${row['created_at'] ?? ''}',
          ),
      ],
      ratings: [
        for (final row in ratingRows)
          PerformanceRatingItem(
            evaluationId: (row['evaluation_id'] as num?)?.toInt() ?? 0,
            criterion: '${row['criterion'] ?? ''}',
            score: (row['score'] as num?)?.toDouble() ?? 0,
          ),
      ],
      feedback: [
        for (final row in feedbackRows)
          PerformanceFeedbackItem(
            id: (row['feedback_id'] as num?)?.toInt() ?? 0,
            manager: '${row['manager_name'] ?? 'Manager'}',
            feedback: '${row['feedback'] ?? ''}',
            createdAt: '${row['created_at'] ?? ''}',
          ),
      ],
      plans: [
        for (final row in planRows)
          () {
            final id = (row['plan_id'] as num?)?.toInt() ?? 0;
            final update = latestProgress[id];
            return ImprovementPlanItem(
              id: id,
              title: '${row['title'] ?? ''}',
              steps: '${row['action_steps'] ?? ''}',
              status: '${row['status'] ?? ''}',
              startDate: row['start_date']?.toString(),
              endDate: row['end_date']?.toString(),
              progress: (update?['progress'] as num?)?.toInt(),
              latestNote: update?['note']?.toString(),
            );
          }(),
      ],
      upcomingDates: [
        for (final row in scheduleRows)
          if (DateTime.tryParse('${row['scheduled_date']}') != null)
            EvaluationScheduleItem(
              periodLabel: '${row['period_label'] ?? 'Performance review'}',
              date: DateTime.parse('${row['scheduled_date']}'),
              status: '${row['status'] ?? 'scheduled'}',
            ),
      ],
    );
  }
}
