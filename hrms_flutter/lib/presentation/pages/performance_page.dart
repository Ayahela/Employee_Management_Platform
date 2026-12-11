import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities/employee.dart';
import '../state/app_scope.dart';
import '../state/app_state.dart';

class PerformancePage extends StatefulWidget {
  const PerformancePage({super.key});

  @override
  State<PerformancePage> createState() => _PerformancePageState();
}

class _PerformancePageState extends State<PerformancePage> {
  int _tab = 0;

  Future<void> _createReview(AppState state, [Employee? selected]) async {
    final employees = state.employees.where((e) => e.status == 'Active').toList();
    if (employees.isEmpty) {
      toast('Add an active employee first.');
      return;
    }
    Employee employee = selected ?? employees.first;
    String cycle = 'Monthly';
    final performance = TextEditingController();
    final score = TextEditingController();
    final goals = TextEditingController();
    final feedback = TextEditingController();
    final plan = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Create performance evaluation'),
          content: SizedBox(
            width: 520,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DropdownButtonFormField<Employee>(
                    value: employee,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Employee'),
                    items: employees.map((e) => DropdownMenuItem(value: e, child: Text('${e.name} · ${e.id}'))).toList(),
                    onChanged: (e) => setDialogState(() => employee = e!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: cycle,
                    decoration: const InputDecoration(labelText: 'Evaluation cycle'),
                    items: const ['Monthly', 'Quarterly', 'Annual'].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
                    onChanged: (v) => setDialogState(() => cycle = v ?? 'Monthly'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(controller: performance, minLines: 3, maxLines: 5, decoration: const InputDecoration(labelText: 'Performance description', hintText: 'Write the employee performance manually...'), validator: (v) => (v == null || v.trim().isEmpty) ? 'Performance description is required' : null),
                  const SizedBox(height: 12),
                  TextFormField(controller: score, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Performance percentage (0–100)'), validator: (v) { final n = double.tryParse(v ?? ''); return n == null || n < 0 || n > 100 ? 'Enter a number from 0 to 100' : null; }),
                  const SizedBox(height: 12),
                  TextFormField(controller: goals, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Performance goals')),
                  const SizedBox(height: 12),
                  TextFormField(controller: feedback, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Manager feedback')),
                  const SizedBox(height: 12),
                  TextFormField(controller: plan, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Improvement plan')),
                  const SizedBox(height: 8),
                  const Text('Rating is calculated automatically from the percentage: 0–49 = 1, 50–64 = 2, 65–79 = 3, 80–89 = 4, 90–100 = 5.', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () { if (formKey.currentState!.validate()) Navigator.pop(dialogContext, true); }, child: const Text('Save evaluation')),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      final error = await state.savePerformanceReview(
        employee: employee, cycle: cycle, performance: performance.text,
        performanceScore: double.parse(score.text), goals: goals.text,
        managerFeedback: feedback.text, improvementPlan: plan.text,
      );
      toast(error ?? 'Performance evaluation saved.');
    }
    performance.dispose(); score.dispose(); goals.dispose(); feedback.dispose(); plan.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reviews = state.performanceReviews;
    final average = reviews.isEmpty ? 0.0 : reviews.map((r) => r.rating).reduce((a, b) => a + b) / reviews.length;
    final needsImprovement = reviews.where((r) => r.rating < 3).length;
    final top = reviews.where((r) => r.rating >= 4.5).length;
    return PageBody(
      title: 'Performance Management',
      subtitle: 'Record employee performance, goals, manager feedback and improvement plans.',
      actions: [FilledButton.icon(onPressed: () => _createReview(state), icon: const Icon(Icons.add), label: const Text('Create evaluation'))],
      children: [
        PageTabs(labels: const ['Evaluations', 'History & goals'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        StatGrid([
          StatData('Average rating', reviews.isEmpty ? '—' : '${average.toStringAsFixed(1)} / 5', 'Based on saved evaluations', AppColors.secondary),
          StatData('Top performers', '$top', 'Rating 4.5 or higher', AppColors.success),
          StatData('Need improvement', '$needsImprovement', 'Rating below 3', AppColors.danger),
          StatData('Saved evaluations', '${reviews.length}', 'From Turso database', AppColors.success),
        ]),
        if (reviews.isEmpty)
          const AppCard(title: 'No evaluations yet', child: Text('Create an evaluation to save employee performance and automatically calculate the rating.'))
        else
          AppCard(
            title: _tab == 0 ? 'Latest evaluations' : 'Evaluation history, goals and feedback',
            child: Column(children: [
              for (final r in reviews)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [Expanded(child: Text(r.employeeName, style: const TextStyle(fontWeight: FontWeight.w700))), Text('${r.rating.toStringAsFixed(1)} / 5', style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.primary))]),
                    const SizedBox(height: 3),
                    Text('${r.cycle} · ${r.reviewedAt.toString().split('.').first}', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    const SizedBox(height: 7),
                    Text('Performance (${r.performanceScore.toStringAsFixed(1)}%): ${r.performance}'),
                    if (_tab == 1) ...[
                      if (r.goals.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Goals: ${r.goals}')),
                      if (r.managerFeedback.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Manager feedback: ${r.managerFeedback}')),
                      if (r.improvementPlan.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 5), child: Text('Improvement plan: ${r.improvementPlan}')),
                    ],
                    const Divider(height: 18),
                  ]),
                ),
            ]),
          ),
      ],
    );
  }
}
