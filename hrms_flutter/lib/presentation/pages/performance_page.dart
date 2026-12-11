import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/performance_goal.dart';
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
                  TextFormField(controller: goals, minLines: 2, maxLines: 4, decoration: const InputDecoration(labelText: 'Performance goals (one per line)')),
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

  Future<void> _editGoal(AppState state, [PerformanceGoal? goal]) async {
    final employees = state.employees.where((e) => e.status == 'Active').toList();
    if (employees.isEmpty) {
      toast('Add an active employee first.');
      return;
    }
    Employee selectedEmployee = employees.firstWhere(
      (e) => e.dbId == goal?.employeeId,
      orElse: () => employees.first,
    );
    final title = TextEditingController(text: goal?.title ?? '');
    final description = TextEditingController(text: goal?.description ?? '');
    final targetDateText = TextEditingController(text: goal?.targetDate == null ? '' : isoDate(goal!.targetDate!));
    DateTime? targetDate = goal?.targetDate;
    final key = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(goal == null ? 'Add performance goal' : 'Edit performance goal'),
          content: SizedBox(
            width: 500,
            child: Form(
              key: key,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  DropdownButtonFormField<Employee>(
                    value: selectedEmployee,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Employee'),
                    items: employees.map((e) => DropdownMenuItem(value: e, child: Text('${e.name} · ${e.id}'))).toList(),
                    onChanged: (e) { if (e != null) setDialogState(() => selectedEmployee = e); },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: title,
                    decoration: const InputDecoration(labelText: 'Goal title'),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Enter a goal title.' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: description,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description / success criteria'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: targetDateText,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Target date (optional)',
                      hintText: 'Choose a target date',
                      suffixIcon: IconButton(
                        tooltip: 'Clear date',
                        icon: const Icon(Icons.close),
                        onPressed: () => setDialogState(() { targetDate = null; targetDateText.clear(); }),
                      ),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: dialogContext,
                        initialDate: targetDate ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setDialogState(() {
                          targetDate = picked;
                          targetDateText.text = isoDate(picked);
                        });
                      }
                    },
                  ),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () { if (key.currentState!.validate()) Navigator.pop(dialogContext, true); },
              child: const Text('Save goal'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final error = await state.savePerformanceGoal(
        goalId: goal?.id,
        employee: selectedEmployee,
        title: title.text,
        description: description.text,
        targetDate: targetDate,
      );
      toast(error ?? (goal == null ? 'Goal created.' : 'Goal updated.'));
    }
    title.dispose();
    description.dispose();
    targetDateText.dispose();
  }

  Future<void> _updateGoalProgress(AppState state, PerformanceGoal goal) async {
    var progress = goal.progress.toDouble();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Update goal progress'),
          content: SizedBox(
            width: 420,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(alignment: Alignment.centerLeft, child: Text(goal.title, style: const TextStyle(fontWeight: FontWeight.w700))),
              const SizedBox(height: 14),
              Text('${progress.round()}%', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.primary)),
              Slider(
                value: progress,
                min: 0,
                max: 100,
                divisions: 100,
                label: '${progress.round()}%',
                onChanged: (v) => setDialogState(() => progress = v),
              ),
              const Text('0% = Not started · 1–99% = In progress · 100% = Completed', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save progress')),
          ],
        ),
      ),
    );
    if (saved == true && mounted) {
      final error = await state.updatePerformanceGoalProgress(goal.id, progress.round());
      toast(error ?? 'Goal progress updated.');
    }
  }

  void _deleteGoal(AppState state, PerformanceGoal goal) {
    confirmDialog(
      context,
      title: 'Delete performance goal?',
      message: '"${goal.title}" will be removed from ${goal.employeeName}\'s goals.',
      confirmLabel: 'Delete',
      danger: true,
      onConfirm: () async {
        final error = await state.deletePerformanceGoal(goal.id);
        toast(error ?? 'Goal deleted.');
      },
    );
  }

  Widget _goalsTab(AppState state) {
    final goals = state.performanceGoals;
    if (goals.isEmpty) {
      return AppCard(
        title: 'Employee goals',
        child: EmptyState(
          title: 'No performance goals yet',
          message: 'Create a goal, assign it to an employee, and then track progress here.',
          actionLabel: 'Add goal',
          onAction: () => _editGoal(state),
        ),
      );
    }
    return AppCard(
      title: 'Employee goals',
      note: 'Edit or delete a goal, or update its progress from 0% to 100%.',
      child: Column(children: [
        for (final goal in goals) ...[
          ListRow(
            title: '${goal.title} · ${goal.employeeName}',
            subtitle: '${goal.description.isEmpty ? 'No description' : goal.description} · Target: ${goal.targetDate == null ? 'Not set' : formatDate(goal.targetDate!)}',
            badge: switch (goal.status.toLowerCase()) {
              'completed' => 'Completed',
              'in_progress' => 'In progress',
              'in progress' => 'In progress',
              _ => 'Not started',
            },
            actions: [
              SmallButton('Progress', () => _updateGoalProgress(state, goal)),
              SmallButton('Edit', () => _editGoal(state, goal)),
              SmallButton('Delete', () => _deleteGoal(state, goal), danger: true),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 52, right: 8, bottom: 8),
            child: Row(children: [
              Expanded(child: LinearProgressIndicator(value: goal.progress / 100)),
              const SizedBox(width: 10),
              Text('${goal.progress}%', style: const TextStyle(fontWeight: FontWeight.w700)),
            ]),
          ),
        ],
      ]),
    );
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
      actions: [
        if (_tab == 2)
          FilledButton.icon(onPressed: () => _editGoal(state), icon: const Icon(Icons.add), label: const Text('Add goal'))
        else
          FilledButton.icon(onPressed: () => _createReview(state), icon: const Icon(Icons.add), label: const Text('Create evaluation')),
      ],
      children: [
        PageTabs(labels: const ['Evaluations', 'History & feedback', 'Goals'], selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        StatGrid([
          StatData('Average rating', reviews.isEmpty ? '—' : '${average.toStringAsFixed(1)} / 5', 'Based on saved evaluations', AppColors.secondary),
          StatData('Top performers', '$top', 'Rating 4.5 or higher', AppColors.success),
          StatData('Need improvement', '$needsImprovement', 'Rating below 3', AppColors.danger),
          StatData('Saved evaluations', '${reviews.length}', 'From Turso database', AppColors.success),
        ]),
        if (_tab == 2)
          _goalsTab(state)
        else if (reviews.isEmpty)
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
