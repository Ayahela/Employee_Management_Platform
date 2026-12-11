import 'package:ems/features/performance/domain/entities/performance_overview.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';

class PerformanceScreen extends StatefulWidget {
  const PerformanceScreen({super.key});

  @override
  State<PerformanceScreen> createState() => _PerformanceScreenState();
}

class _PerformanceScreenState extends State<PerformanceScreen> {
  PerformanceOverview? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await AppServices.loadPerformanceOverview();
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('PERFORMANCE LOAD ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load performance data from Turso. Please check your connection.';
      });
    }
  }

  String _pretty(String value) {
    if (value.isEmpty) return 'Not specified';
    return value.replaceAll('_', ' ').split(' ').map((part) {
      if (part.isEmpty) return part;
      return '${part[0].toUpperCase()}${part.substring(1)}';
    }).join(' ');
  }

  String _dateLabel(String? value) {
    if (value == null || value.isEmpty) return 'Date not set';
    final date = DateTime.tryParse(value);
    return date == null ? value : slashDate(date);
  }

  Map<String, double> _criterionAverages(List<PerformanceRatingItem> ratings) {
    final values = <String, List<double>>{};
    for (final rating in ratings) {
      values.putIfAbsent(rating.criterion, () => []).add(rating.score);
    }
    return {
      for (final entry in values.entries)
        entry.key: entry.value.reduce((a, b) => a + b) / entry.value.length,
    };
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return AppBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('My Performance', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.ink)),
              ),
              IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh_rounded, color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w600)))
                    : data == null
                        ? const Center(child: Text('No performance data available.'))
                        : _content(data),
          ),
        ],
      ),
    );
  }

  Widget _content(PerformanceOverview data) => RefreshIndicator(
    onRefresh: _load,
    color: AppColors.primary,
    child: ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        _upcomingDates(data.upcomingDates),
        const SizedBox(height: 16),
        const SectionTitle('Performance Goals'),
        if (data.goals.isEmpty)
          _emptyCard('No performance goals have been assigned yet.')
        else
          for (final goal in data.goals) _goalCard(goal),
        const SizedBox(height: 14),
        const SectionTitle('Evaluation History'),
        if (data.evaluations.isEmpty)
          _emptyCard('No performance evaluations are available yet.')
        else
          for (final evaluation in data.evaluations) _evaluationCard(evaluation, data.ratings),
        const SizedBox(height: 14),
        const SectionTitle('Strengths & Areas to Improve'),
        _strengthsCard(_criterionAverages(data.ratings)),
        const SizedBox(height: 14),
        const SectionTitle('Manager Feedback'),
        if (data.feedback.isEmpty)
          _emptyCard('No manager feedback has been recorded yet.')
        else
          for (final item in data.feedback) _feedbackCard(item),
        const SizedBox(height: 14),
        const SectionTitle('Improvement Plans & Progress'),
        if (data.plans.isEmpty)
          _emptyCard('No improvement plans have been assigned.')
        else
          for (final plan in data.plans) _planCard(plan),
      ],
    ),
  );

  Widget _upcomingDates(List<EvaluationScheduleItem> items) => GlassCard(
    bordered: true,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Icon(Icons.event_available_rounded, color: AppColors.primary), SizedBox(width: 8), Text('Upcoming Evaluation Dates', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink))]),
      const SizedBox(height: 10),
      if (items.isEmpty)
        const Text('No upcoming evaluation date has been scheduled yet.', style: TextStyle(color: AppColors.grey, fontSize: 12))
      else
        for (final item in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(children: [
              const Icon(Icons.calendar_month_rounded, color: AppColors.secondary, size: 19),
              const SizedBox(width: 9),
              Expanded(child: Text(item.periodLabel, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink))),
              Text(fullDate(item.date), style: const TextStyle(fontSize: 11, color: AppColors.grey, fontWeight: FontWeight.w700)),
            ]),
          ),
    ]),
  );

  Widget _goalCard(PerformanceGoalItem goal) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink))),
        _statusPill(_pretty(goal.status)),
      ]),
      if (goal.description.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(goal.description, style: const TextStyle(fontSize: 12, color: AppColors.grey)),
      ],
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: LinearProgressIndicator(value: goal.progress / 100, minHeight: 8, backgroundColor: AppColors.lightGrey, color: AppColors.primary))),
        const SizedBox(width: 10),
        Text('${goal.progress}%', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary)),
      ]),
      const SizedBox(height: 7),
      Text('Target date: ${_dateLabel(goal.targetDate)}', style: const TextStyle(fontSize: 11, color: AppColors.grey)),
    ])),
  );

  Widget _evaluationCard(PerformanceEvaluationItem evaluation, List<PerformanceRatingItem> allRatings) {
    final ratings = allRatings.where((r) => r.evaluationId == evaluation.id).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: GlassCard(child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 8),
        title: Text(evaluation.periodLabel.isEmpty ? 'Evaluation #${evaluation.id}' : evaluation.periodLabel, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink)),
        subtitle: Text('${_pretty(evaluation.periodType)} • ${_pretty(evaluation.status)}', style: const TextStyle(fontSize: 11, color: AppColors.grey)),
        trailing: evaluation.score == null
            ? const Icon(Icons.chevron_right_rounded, color: AppColors.grey)
            : Text(evaluation.score!.toStringAsFixed(1), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primary)),
        children: [
          if (evaluation.summary.isNotEmpty)
            Align(alignment: Alignment.centerLeft, child: Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(evaluation.summary, style: const TextStyle(fontSize: 12, color: AppColors.ink)))),
          Align(alignment: Alignment.centerLeft, child: Text('Evaluated: ${_dateLabel(evaluation.evaluatedAt)}', style: const TextStyle(fontSize: 11, color: AppColors.grey))),
          const SizedBox(height: 8),
          if (ratings.isEmpty)
            const Align(alignment: Alignment.centerLeft, child: Text('No detailed ratings recorded.', style: TextStyle(fontSize: 12, color: AppColors.grey)))
          else
            for (final rating in ratings)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Expanded(child: Text(rating.criterion, style: const TextStyle(fontSize: 12, color: AppColors.ink))),
                  Text(rating.score.toStringAsFixed(1), style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
                ]),
              ),
        ],
      )),
    );
  }

  Widget _strengthsCard(Map<String, double> averages) {
    if (averages.isEmpty) return _emptyCard('Strengths and improvement areas will appear after evaluation ratings are entered.');
    final sorted = averages.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final strengths = sorted.take(3).toList();
    final weaknesses = sorted.reversed.take(sorted.length > 3 ? 3 : sorted.length).toList();
    return GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Strongest criteria', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.success)),
      const SizedBox(height: 7),
      for (final item in strengths) _criterionRow(item.key, item.value, AppColors.success),
      const SizedBox(height: 12),
      const Text('Criteria to improve', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.warning)),
      const SizedBox(height: 7),
      for (final item in weaknesses) _criterionRow(item.key, item.value, AppColors.warning),
      const SizedBox(height: 4),
      const Text('These are ranked from your recorded ratings; the app does not invent missing scores.', style: TextStyle(fontSize: 10, color: AppColors.grey)),
    ]));
  }

  Widget _criterionRow(String title, double score, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Expanded(child: Text(title, style: const TextStyle(fontSize: 12, color: AppColors.ink))),
      Text(score.toStringAsFixed(1), style: TextStyle(fontWeight: FontWeight.w900, color: color)),
    ]),
  );

  Widget _feedbackCard(PerformanceFeedbackItem item) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [const Icon(Icons.person_outline_rounded, color: AppColors.primary, size: 18), const SizedBox(width: 7), Expanded(child: Text(item.manager, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink))), Text(_dateLabel(item.createdAt), style: const TextStyle(fontSize: 10, color: AppColors.grey))]),
      const SizedBox(height: 8),
      Text(item.feedback, style: const TextStyle(fontSize: 12, color: AppColors.ink)),
    ])),
  );

  Widget _planCard(ImprovementPlanItem plan) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: GlassCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [Expanded(child: Text(plan.title, style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.ink))), _statusPill(_pretty(plan.status))]),
      if (plan.steps.isNotEmpty) ...[const SizedBox(height: 7), Text(plan.steps, style: const TextStyle(fontSize: 12, color: AppColors.grey))],
      const SizedBox(height: 9),
      if (plan.progress != null) ...[
        Row(children: [Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(12), child: LinearProgressIndicator(value: (plan.progress!.clamp(0, 100)) / 100, minHeight: 8, backgroundColor: AppColors.lightGrey, color: AppColors.secondary))), const SizedBox(width: 10), Text('${plan.progress}%', style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.secondary))]),
        if (plan.latestNote?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 7), child: Text(plan.latestNote!, style: const TextStyle(fontSize: 11, color: AppColors.grey))),
      ] else
        const Text('No progress update has been recorded yet.', style: TextStyle(fontSize: 11, color: AppColors.grey)),
      const SizedBox(height: 7),
      Text('Start: ${_dateLabel(plan.startDate)}  •  End: ${_dateLabel(plan.endDate)}', style: const TextStyle(fontSize: 10, color: AppColors.grey)),
    ])),
  );

  Widget _statusPill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(color: AppColors.primary.withAlpha(25), borderRadius: BorderRadius.circular(30)),
    child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary)),
  );

  Widget _emptyCard(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: GlassCard(child: Text(text, style: const TextStyle(fontSize: 12, color: AppColors.grey))),
  );
}
