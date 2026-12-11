import 'package:flutter/material.dart';

import '../state/app_scope.dart';
import '../state/app_state.dart';
import '../../domain/entities/department.dart';
import '../../domain/entities/recruitment.dart';
import '../layout/app_page.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_table.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../forms/document_actions.dart';
import '../forms/hr_forms.dart';
import '../forms/payslip_dialog.dart';

class RecruitmentPage extends StatefulWidget {
  const RecruitmentPage({super.key});

  @override
  State<RecruitmentPage> createState() => _RecruitmentPageState();
}

class _RecruitmentPageState extends State<RecruitmentPage> {
  int _tab = 0;
  String _query = '';

  void _move(AppState state, Candidate c, String stage) {
    state.updateCandidateStage(c, stage).then(
      (error) => toast(error ?? '${c.name} moved to $stage in Turso'),
    );
  }

  Future<void> _acceptCandidate(AppState state, Candidate candidate) async {
    final error = await state.updateCandidateStage(candidate, 'Accepted');
    if (error != null) {
      toast(error);
      return;
    }
    if (!mounted) return;
    toast('${candidate.name} accepted. Complete the employee details.');
    goTo(
      context,
      Uri(
        path: AppPage.employees.route,
        queryParameters: {'newEmployee': candidate.name},
      ).toString(),
    );
  }

  void _uploadCv(AppState state) {
    formDialog(
      context,
      title: 'Upload CV',
      subtitle: 'Adds the candidate to Applied.',
      submitLabel: 'Add candidate',
      fields: [
        const Field('name', 'Candidate name', required: true),
        Field('position', 'Applied position', type: FieldType.choice, options: [for (final v in state.vacancies) v.title], required: true),
        const Field('file', 'Choose CV file', type: FieldType.file),
      ],
      onSubmit: (v) async {
        final error=await state.addCandidate(Candidate(v['name']!,v['position']!,DateTime.now().toIso8601String().substring(0,10),'Applied'));
        toast(error ?? 'Candidate added to Turso');
      },
    );
  }

  void _schedule(AppState state) {
    final open = state.candidates.where((c) => c.stage != 'Accepted' && c.stage != 'Rejected');
    formDialog(
      context,
      title: 'Schedule interview',
      submitLabel: 'Schedule',
      fields: [
        Field('who', 'Candidate', type: FieldType.choice, options: [for (final c in open) c.name], required: true),
        const Field('date', 'Date', type: FieldType.date, required: true),
        const Field('time', 'Time', type: FieldType.time, required: true),
        const Field('mode', 'Format', type: FieldType.choice, options: ['Video call', 'On site', 'Phone'], initial: 'Video call'),
        const Field('panel', 'Interviewers'),
      ],
      onSubmit: (v) => _move(state, state.candidates.firstWhere((c) => c.name == v['who']), 'Interview'),
    );
  }

  Widget _card(AppState state, Candidate c) {
    const pipelineStages = ['Applied', 'Under Review', 'Interview', 'Rejected'];
    final i = pipelineStages.indexOf(c.stage);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        PersonCell(c.name, subtitle: c.position),
        const SizedBox(height: 8),
        Text('Applied ${c.applied}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        TextButton.icon(
          onPressed: () => toast('CV preview is not connected yet'),
          icon: const Icon(Icons.attach_file, size: 14),
          label: Text('${c.name.split(' ').first}_CV.pdf', style: const TextStyle(fontSize: 12)),
        ),
        StatusBadge(c.stage),
        const SizedBox(height: 8),
        Wrap(spacing: 4, runSpacing: 4, children: [
          if (i > 0 && i < 3) SmallButton('←', () => _move(state, c, pipelineStages[i - 1])),
          if (i >= 0 && i < 3) ...[
            if (i < 2) SmallButton('→', () => _move(state, c, pipelineStages[i + 1])),
            SmallButton('Accept', () => _acceptCandidate(state, c)),
            SmallButton(
              'Reject',
              () => confirmDialog(context, title: 'Reject candidate?', message: '${c.name} will move to Rejected.', confirmLabel: 'Reject', danger: true, onConfirm: () => _move(state, c, 'Rejected')),
              danger: true,
            ),
          ],
          if (c.stage == 'Rejected') SmallButton('Reconsider', () => _move(state, c, 'Under Review')),
        ]),
      ]),
    );
  }

  /// Cards can be dragged between columns or moved with the buttons.
  Widget _board(AppState state) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final stage in const ['Applied', 'Under Review', 'Interview', 'Rejected'])
          DragTarget<Candidate>(
            onAcceptWithDetails: (d) {
              if (d.data.stage != stage) _move(state, d.data, stage);
            },
            builder: (context, hovering, _) {
              final cards = state.candidates.where((c) => c.stage == stage).toList();
              return Container(
                width: 240,
                margin: const EdgeInsets.only(right: 12),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: hovering.isEmpty ? const Color(0xFFEDF1F8) : const Color(0xFFDDE6F5), borderRadius: BorderRadius.circular(10)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [Expanded(child: Text(stage, style: const TextStyle(fontWeight: FontWeight.w600))), Text('${cards.length}')]),
                  for (final c in cards)
                    LongPressDraggable<Candidate>(
                      data: c,
                      delay: const Duration(milliseconds: 150),
                      feedback: Material(color: Colors.transparent, child: Chip(label: Text(c.name))),
                      childWhenDragging: Opacity(opacity: .4, child: _card(state, c)),
                      child: _card(state, c),
                    ),
                  if (cards.isEmpty) const Padding(padding: EdgeInsets.all(18), child: Text('No candidates', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted))),
                ]),
              );
            },
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    int inStage(String s) => state.candidates.where((c) => c.stage == s).length;

    return PageBody(
      title: 'Recruitment',
      subtitle: 'Vacancies and candidate pipeline.',
      actions: [
        OutlinedButton(onPressed: () => _uploadCv(state), child: const Text('Upload CV')),
        OutlinedButton(onPressed: () => _schedule(state), child: const Text('Schedule interview')),
        FilledButton(onPressed: () => vacancyForm(context, state), child: const Text('Create vacancy')),
      ],
      children: [
        PageTabs(
          labels: const ['Pipeline', 'Vacancies', 'Applications'],
          selected: _tab,
          onSelect: (i) => setState(() {
            _tab = i;
            _query = '';
          }),
        ),
        if (_tab == 0) ...[
          StatGrid([
            StatData('Open positions', '${state.vacancies.where((v) => v.status == 'Active').length}', 'Active vacancies', AppColors.secondary),
            StatData('Total candidates', '${state.candidates.length}', 'In this pipeline'),
            StatData('Interviews scheduled', '${inStage('Interview')}', 'Next: 30 Nov', AppColors.warning),
            StatData('Rejected candidates', '${inStage('Rejected')}', 'Removed after 7 days', AppColors.danger),
          ]),
          AppCard(title: 'Pipeline', note: 'Press and drag, or use the buttons', child: _board(state)),
        ] else if (_tab == 1)
          AppTable<Vacancy>(
            title: 'Job vacancies',
            rows: state.vacancies,
            searchText: (v) => v.title,
            columns: [
              Col('Position', (v) => textCell(v.title), flex: 18, sort: (v) => v.title),
              Col('Department', (v) => textCell(v.department), flex: 14, sort: (v) => v.department),
              Col('Openings', (v) => textCell('${v.openings}'), flex: 7, sort: (v) => v.openings),
              Col('Applications', (v) => textCell('${state.candidates.where((c) => c.position == v.title).length}'), flex: 9),
              Col('Status', (v) => StatusBadge(v.status), flex: 8),
              Col(
                'Actions',
                (v) => Wrap(spacing: 4, runSpacing: 4, children: [
                  SmallButton('Edit', () => vacancyForm(context, state, v)),
                  SmallButton('View applications', () => setState(() {
                        _tab = 2;
                        _query = v.title;
                      })),
                ]),
                flex: 18,
              ),
            ],
          )
        else
          AppTable<Candidate>(
            title: 'Applications',
            rows: state.candidates,
            initialQuery: _query,
            minWidth: 700,
            searchText: (c) => '${c.name} ${c.position}',
            columns: [
              Col('Candidate', (c) => PersonCell(c.name), flex: 16, sort: (c) => c.name),
              Col('Position', (c) => textCell(c.position), flex: 16, sort: (c) => c.position),
              Col('Applied', (c) => textCell(c.applied)),
              Col('Stage', (c) => StatusBadge(c.stage), sort: (c) => c.stage),
            ],
          ),
      ],
    );
  }
}
