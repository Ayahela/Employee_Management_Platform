import 'package:flutter/material.dart';

import '../data/app_state.dart';
import '../data/format.dart';
import '../data/models.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';

const leaveTypes = ['Annual', 'Sick', 'Emergency', 'Unpaid'];
const documentTypes = ['Employment contract', 'National ID copy', 'Non-disclosure agreement', 'Training certificate', 'Probation agreement'];

void employeeForm(BuildContext context, AppState state, [Employee? e]) {
  formDialog(
    context,
    title: e == null ? 'Add employee' : 'Edit employee',
    submitLabel: e == null ? 'Add employee' : 'Save changes',
    fields: [
      const Field('photo', 'Upload profile picture', type: FieldType.file),
      Field('name', 'Full name', required: true, initial: e?.name ?? ''),
      Field('email', 'Email', type: FieldType.email, required: true, initial: e?.email ?? ''),
      const Field('phone', 'Phone number'),
      Field('id', 'Employee ID', required: true, initial: e?.id ?? 'EMP-${1130 + state.employees.length}'),
      Field('department', 'Department', type: FieldType.choice, options: state.departmentNames, initial: e?.department ?? 'Engineering'),
      Field('position', 'Job position', required: true, initial: e?.position ?? ''),
      Field('hired', 'Employment date', type: FieldType.date, required: true, initial: e == null ? '' : isoDate(e.hired)),
      Field('salary', 'Basic salary (USD)', type: FieldType.number, required: true, initial: e == null ? '' : '${e.basic.round()}'),
      Field('status', 'Employment status', type: FieldType.choice, options: const ['Active', 'Inactive'], initial: e?.status ?? 'Active'),
    ],
    validate: (v) {
      if (!v['email']!.contains('@')) return 'Enter a valid email address.';
      if (double.tryParse(v['salary']!) == null) return 'Salary must be a number.';
      if (state.employees.any((x) => x != e && x.id == v['id'])) return 'That employee ID is already in use.';
      return null;
    },
    // The email field is collected for your API; the sample model derives it from the name.
    onSubmit: (v) {
      state.update(() {
        final target = e ??
            Employee(id: '', name: '', department: '', position: '', hired: state.today, basic: 0, payStatus: 'Pending');
        target
          ..id = v['id']!
          ..name = v['name']!
          ..department = v['department']!
          ..position = v['position']!
          ..hired = DateTime.parse(v['hired']!)
          ..basic = double.parse(v['salary']!)
          ..status = v['status']!;
        if (e == null) state.employees.insert(0, target);
      });
      toast(e == null ? '${v['name']} added' : 'Employee updated');
    },
  );
}

void uploadForm(BuildContext context, AppState state) {
  formDialog(
    context,
    title: 'Upload document',
    subtitle: 'PDF, JPG or PNG up to 10 MB.',
    submitLabel: 'Upload',
    fields: [
      Field('who', 'Employee', type: FieldType.choice, options: [for (final e in state.employees.take(6)) e.name], required: true),
      const Field('type', 'Document type', type: FieldType.choice, options: documentTypes, required: true),
      const Field('expires', 'Expiration date', type: FieldType.date),
      const Field('file', 'Choose file', type: FieldType.file),
    ],
    onSubmit: (v) {
      state.update(() => state.documents.insert(0, DocumentRecord(v['who']!, v['type']!, state.today, DateTime.tryParse(v['expires']!), 'Valid')));
      toast('Document record added');
    },
  );
}

void announcementForm(BuildContext context, AppState state) {
  formDialog(
    context,
    title: 'Create announcement',
    fields: [
      const Field('title', 'Title', required: true),
      Field('date', 'Publication date', type: FieldType.date, initial: isoDate(state.today)),
      const Field('body', 'Description', type: FieldType.multiline, required: true),
      Field('audience', 'Target audience', type: FieldType.choice, options: ['All employees', ...state.departmentNames], initial: 'All employees'),
      const Field('status', 'Status', type: FieldType.choice, options: ['Draft', 'Scheduled', 'Published'], initial: 'Draft'),
    ],
    onSubmit: (v) {
      state.update(() => state.announcements.insert(0, Announcement(v['title']!, v['body']!, v['audience']!, DateTime.tryParse(v['date']!) ?? state.today, v['status']!)));
      toast('Announcement saved');
    },
  );
}

void vacancyForm(BuildContext context, AppState state, [Vacancy? job]) {
  formDialog(
    context,
    title: job == null ? 'Create job vacancy' : 'Edit vacancy',
    fields: [
      Field('title', 'Job title', required: true, initial: job?.title ?? ''),
      Field('openings', 'Openings', type: FieldType.number, initial: '${job?.openings ?? 1}'),
      Field('department', 'Department', type: FieldType.choice, options: state.departmentNames, initial: job?.department ?? 'Engineering'),
      Field('status', 'Status', type: FieldType.choice, options: const ['Active', 'Draft'], initial: job?.status ?? 'Active'),
    ],
    onSubmit: (v) {
      state.update(() {
        final target = job ?? Vacancy('', '', 1);
        target
          ..title = v['title']!
          ..department = v['department']!
          ..openings = int.tryParse(v['openings']!) ?? 1
          ..status = v['status']!;
        if (job == null) state.vacancies.add(target);
      });
      toast('Vacancy saved');
    },
  );
}

void evaluationForm(BuildContext context, AppState state, [Employee? employee]) {
  final people = employee == null ? state.employees : [employee];
  if (people.isEmpty) return;
  formDialog(
    context,
    title: 'Performance evaluation',
    subtitle: 'Rate performance, set goals and add feedback.',
    submitLabel: 'Submit evaluation',
    fields: [
      Field('who', 'Employee', type: FieldType.choice, options: [for (final e in people) e.name], initial: people.first.name),
      const Field('cycle', 'Cycle', type: FieldType.choice, options: ['Monthly', 'Annual'], initial: 'Monthly'),
      const Field('rating', 'Rating (1 to 5)', type: FieldType.choice, options: ['1', '2', '3', '4', '5'], required: true),
      const Field('goals', 'Employee goals', type: FieldType.multiline),
      const Field('feedback', 'Manager feedback', type: FieldType.multiline, required: true),
      const Field('plan', 'Improvement plan (if needed)', type: FieldType.multiline),
    ],
    onSubmit: (v) {
      final target = people.firstWhere((e) => e.name == v['who']);
      state.update(() => state.scores[target.id] = double.parse(v['rating']!));
      toast('Evaluation saved for ${target.name}');
    },
  );
}

enum SalaryChange { salary, bonus, deduction }

void salaryForm(BuildContext context, AppState state, Employee e, SalaryChange kind) {
  final label = switch (kind) {
    SalaryChange.salary => 'Edit salary',
    SalaryChange.bonus => 'Add bonus',
    SalaryChange.deduction => 'Add deduction',
  };
  (double, double, double) apply(Map<String, String> v) {
    final amount = double.tryParse(v['amount'] ?? '') ?? 0;
    return (
      kind == SalaryChange.salary ? amount : e.basic,
      e.bonus + (kind == SalaryChange.bonus ? amount : 0),
      e.deductions + (kind == SalaryChange.deduction ? amount : 0),
    );
  }

  formDialog(
    context,
    title: label,
    subtitle: e.name,
    fields: [
      Field('amount', kind == SalaryChange.salary ? 'Basic salary' : 'Amount', type: FieldType.number, required: true, initial: kind == SalaryChange.salary ? '${e.basic.round()}' : ''),
      const Field('note', 'Note'),
    ],
    validate: (v) {
      final amount = double.tryParse(v['amount']!);
      return amount == null || amount < 0 ? 'Enter a positive number.' : null;
    },
    preview: (v) {
      final (basic, bonus, deductions) = apply(v);
      return DetailGrid([
        ('Basic', money(basic)),
        ('Bonus + overtime', money(bonus + e.overtime)),
        ('Deductions', money(deductions)),
        ('Net salary', money(basic + bonus + e.overtime - deductions)),
      ]);
    },
    onSubmit: (v) {
      final (basic, bonus, deductions) = apply(v);
      state.update(() {
        e
          ..basic = basic
          ..bonus = bonus
          ..deductions = deductions;
      });
      toast('$label saved for ${e.name}');
    },
  );
}

void payslipDialog(BuildContext context, Employee e) {
  // Illustrative split. Use your payroll rules for real deductions.
  final tax = (e.deductions * .6).roundToDouble();
  Widget section(String title, List<(String, double)> lines) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(color: AppColors.background, padding: const EdgeInsets.all(8), child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600))),
        for (final (k, v) in lines)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(children: [Expanded(child: Text(k)), Text(money(v))]),
          ),
      ]);

  showDialog<void>(
    context: context,
    builder: (c) => AppDialog(
      title: 'Payslip preview',
      actions: [
        OutlinedButton(onPressed: () => Navigator.pop(c), child: const Text('Close')),
        // Add the `pdf` and `printing` packages to print or save this layout.
        FilledButton(onPressed: () => toast('Printing is not connected yet'), child: const Text('Print')),
      ],
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(border: Border.all(color: const Color(0xFFD5DCE9)), borderRadius: BorderRadius.circular(8)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Row(children: [
            Expanded(child: Text('HRMS\n[Company legal name and address]', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600))),
            Text('Payslip\nNovember 2026', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.w600)),
          ]),
          const Divider(thickness: 3, color: AppColors.primary),
          DetailGrid([('Employee', e.name), ('Employee ID', e.id), ('Department', e.department), ('Position', e.position)]),
          const SizedBox(height: 14),
          section('Earnings', [('Basic salary', e.basic), ('Bonuses', e.bonus), ('Overtime', e.overtime)]),
          section('Deductions', [('Tax', tax), ('Insurance', e.deductions - tax)]),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(8)),
            child: Row(children: [
              const Expanded(child: Text('Net salary', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
              Text(money(e.net), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
            ]),
          ),
        ]),
      ),
    ),
  );
}

void decideLeave(BuildContext context, AppState state, LeaveRequest l, String status) {
  final approve = status == 'Approved';
  confirmDialog(
    context,
    title: approve ? 'Approve leave request?' : 'Reject leave request?',
    message: '${l.name}, ${l.days} day(s) of ${l.type.toLowerCase()} leave. The employee will be notified.',
    confirmLabel: approve ? 'Approve' : 'Reject',
    danger: !approve,
    onConfirm: () {
      state.update(() => l.status = status);
      toast('Leave request ${status.toLowerCase()}');
    },
  );
}
