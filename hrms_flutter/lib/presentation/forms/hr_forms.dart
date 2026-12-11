import 'package:flutter/material.dart';

import '../../core/config/turso_config.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/document_record.dart';
import '../../domain/entities/employee.dart';
import '../../domain/entities/leave_request.dart';
import '../../domain/entities/notification.dart';
import '../../domain/entities/recruitment.dart';
import '../state/app_state.dart';

String _nextEmployeeCode(AppState state) {
  final usedCodes = state.employees
      .map((employee) => employee.id.trim().toUpperCase())
      .where((code) => code.isNotEmpty)
      .toSet();
  var candidate = 1130;
  while (usedCodes.contains('EMP-$candidate')) {
    candidate++;
  }
  return 'EMP-$candidate';
}

void employeeForm(BuildContext context, AppState state, [Employee? e, String initialName = '']) {
  final suggestedEmployeeCode = e?.id ?? _nextEmployeeCode(state);
  formDialog(
    context,
    title: e == null ? 'Add employee' : 'Edit employee',
    submitLabel: e == null ? 'Add employee' : 'Save changes',
    fields: [
      const Field('photo', 'Upload profile picture', type: FieldType.file),
      Field('name', 'Full name', required: true, initial: e?.name ?? initialName),
      Field('email', 'Email', type: FieldType.email, required: true, initial: e?.email ?? ''),
      if (e == null) const Field('password', 'Initial password', type: FieldType.password, required: true),
      Field('phone', 'Phone number', initial: e?.phone ?? ''),
      Field('id', 'Employee ID', required: true, initial: suggestedEmployeeCode),
      Field(
        'department',
        'Department',
        type: FieldType.choice,
        options: state.departmentNames,
        initial: e?.department ??
            (TursoConfig.configured && state.departmentNames.isNotEmpty
                ? state.departmentNames.first
                : ''),
      ),
      Field('position', 'Job position', required: true, initial: e?.position ?? ''),
      Field(
        'hired',
        'Employment date',
        type: FieldType.date,
        required: true,
        initial: e == null ? '' : isoDate(e.hired),
      ),
      Field(
        'salary',
        'Basic salary (USD)',
        type: FieldType.number,
        required: true,
        initial: e == null ? '' : '${e.basic.round()}',
      ),
      Field(
        'status',
        'Employment status',
        type: FieldType.choice,
        options: const ['Active', 'Inactive'],
        initial: e?.status ?? 'Active',
      ),
    ],
    validate: (v) {
      if (!v['email']!.contains('@')) return 'Enter a valid email address.';
      if (e == null && (v['password'] ?? '').trim().length < 6) return 'Password must be at least 6 characters.';
      final salary = double.tryParse(v['salary']!);
      if (salary == null || salary < 0) return 'Salary must be a positive number.';
      final enteredCode = v['id']!.trim().toUpperCase();
      if (enteredCode.isEmpty) return 'Enter an employee ID.';
      if (state.employees.any(
        (x) => x != e && x.id.trim().toUpperCase() == enteredCode,
      )) {
        return 'That employee ID is already in use. Choose another one.';
      }
      return null;
    },
    onSubmitFiles: (v, files) async {
      final photo = files['photo'];
      final draft = Employee(
        id: v['id']!.trim(),
        name: v['name']!,
        email: v['email']!,
        phone: v['phone']!,
        department: v['department']!,
        position: v['position']!,
        hired: DateTime.parse(v['hired']!),
        basic: double.parse(v['salary']!),
        status: v['status']!,
        payStatus: e?.payStatus ?? 'Pending',
        role: e?.role ?? 'employee',
        bonus: e?.bonus ?? 0,
        deductions: e?.deductions ?? 0,
        overtime: e?.overtime ?? 0,
      );
      final error = await state.saveEmployee(
        e,
        draft,
        photoBytes: photo?.bytes,
        photoName: photo?.name,
        password: e == null ? v['password'] : null,
      );
      toast(error ?? (e == null ? '${v['name']} added' : 'Employee updated'));
    },
  );
}

void uploadForm(BuildContext context, AppState state, [Employee? employee]) {
  String label(Employee x) => '${x.name} (${x.id})';
  formDialog(
    context,
    title: 'Upload document',
    subtitle: 'PDF, JPG or PNG up to 10 MB.',
    submitLabel: 'Upload',
    fields: [
      Field(
        'who',
        'Employee',
        type: FieldType.choice,
        options: [for (final e in state.employees) label(e)],
        required: true,
        initial: employee == null ? '' : label(employee),
      ),
      const Field(
        'type',
        'Document type',
        type: FieldType.choice,
        options: AppConstants.documentTypes,
        required: true,
      ),
      const Field('expires', 'Expiration date', type: FieldType.date),
      Field(
        'file',
        'Choose file',
        type: FieldType.file,
        required: TursoConfig.configured,
      ),
    ],
    onSubmitFiles: (v, files) async {
      if (!TursoConfig.configured) { toast('Turso connection is required.'); return; }
      final target = state.employees.firstWhere((e) => label(e) == v['who']);
      final file = files['file'];
      final error = await state.uploadDocument(
        target,
        v['type']!,
        DateTime.tryParse(v['expires']!),
        bytes: file?.bytes,
        fileName: file?.name,
      );
      toast(error ?? 'Document uploaded');
    },
  );
}


void renewDocumentForm(BuildContext context, AppState state, DocumentRecord document) {
  if (!state.employees.any((e) => e.dbId == document.employeeId)) { toast('The employee linked to this document could not be found.'); return; }
  formDialog(
    context,
    title: 'Renew ${document.type}',
    subtitle: 'This updates the existing document record for ${document.employee}.',
    submitLabel: 'Save renewal',
    fields: [
      Field('expires', 'New expiration date', type: FieldType.date, required: true, initial: document.expires == null ? '' : isoDate(document.expires!)),
      const Field('file', 'Replacement document', type: FieldType.file, required: true),
    ],
    validate: (v) => DateTime.tryParse(v['expires'] ?? '') == null ? 'Choose a valid expiration date.' : null,
    onSubmitFiles: (v, files) async {
      final file = files['file'];
      if (file == null || file.bytes == null) {
        toast('Choose the renewed document file.');
        return;
      }
      final error = await state.renewDocument(
        document,
        DateTime.parse(v['expires']!),
        bytes: file.bytes!,
        fileName: file.name,
      );
      toast(error ?? 'Document renewed and existing record updated.');
    },
  );
}

void announcementForm(BuildContext context, AppState state) {
  formDialog(
    context,
    title: 'Create announcement',
    fields: [
      const Field('title', 'Title', required: true),
      Field(
        'date',
        'Publication date',
        type: FieldType.date,
        initial: isoDate(state.today),
      ),
      const Field('body', 'Description', type: FieldType.multiline, required: true),
      Field(
        'audience',
        'Target audience',
        type: FieldType.choice,
        options: ['All employees', ...state.departmentNames],
        initial: 'All employees',
      ),
      const Field(
        'status',
        'Status',
        type: FieldType.choice,
        options: ['Draft', 'Scheduled', 'Published'],
        initial: 'Draft',
      ),
    ],
    onSubmit: (v) async {
      final a=Announcement(v['title']!,v['body']!,v['audience']!,DateTime.tryParse(v['date']!)??state.today,v['status']!);
      final error=await state.createAnnouncement(a);
      toast(error ?? 'Announcement saved to Turso');
    },
  );
}

void broadcastAnnouncementForm(BuildContext context, AppState state) {
  formDialog(
    context,
    title: 'Send company announcement',
    subtitle: 'This message will be saved and sent to every active employee.',
    submitLabel: 'Send to all employees',
    fields: const [
      Field('title', 'Announcement title', required: true),
      Field('body', 'Message', type: FieldType.multiline, required: true),
    ],
    onSubmit: (v) async {
      final error = await state.broadcastAnnouncement(v['title']!, v['body']!);
      toast(error ?? 'Announcement sent to all active employees');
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
      Field(
        'department',
        'Department',
        type: FieldType.choice,
        options: state.departmentNames,
        initial: job?.department ?? (state.departmentNames.isEmpty ? '' : state.departmentNames.first),
      ),
      Field(
        'status',
        'Status',
        type: FieldType.choice,
        options: const ['Active', 'Draft'],
        initial: job?.status ?? 'Active',
      ),
    ],
    onSubmit: (v) async {
      final draft=Vacancy(v['title']!,v['department']!,int.tryParse(v['openings']!)??1,v['status']!);
      if(job==null) { final error=await state.addVacancy(draft); toast(error ?? 'Vacancy saved to Turso'); }
      else { final error=await state.updateVacancy(job,draft); toast(error ?? 'Vacancy updated in Turso'); }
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
      Field(
        'who',
        'Employee',
        type: FieldType.choice,
        options: [for (final e in people) e.name],
        initial: people.first.name,
      ),
      const Field(
        'cycle',
        'Cycle',
        type: FieldType.choice,
        options: ['Monthly', 'Annual'],
        initial: 'Monthly',
      ),
      const Field('performance', 'Performance description', type: FieldType.multiline, required: true),
      const Field('percentage', 'Performance percentage (0–100)', type: FieldType.number, required: true),
      const Field('goals', 'Employee goals', type: FieldType.multiline),
      const Field('feedback', 'Manager feedback', type: FieldType.multiline, required: true),
      const Field('plan', 'Improvement plan (if needed)', type: FieldType.multiline),
    ],
    onSubmit: (v) async {
      final target=people.firstWhere((e)=>e.name==v['who']);
      final score=double.parse(v['percentage']!);
      final error=await state.savePerformanceReview(employee:target,cycle:v['cycle']!,performance:v['performance']!,performanceScore:score,goals:v['goals']??'',managerFeedback:v['feedback']??'',improvementPlan:v['plan']??'');
      toast(error ?? 'Evaluation saved for ${target.name}');
    },
  );
}

enum SalaryChange { salary, bonus, deduction }

void salaryForm(
  BuildContext context,
  AppState state,
  Employee e,
  SalaryChange kind,
) {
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
      Field(
        'amount',
        kind == SalaryChange.salary ? 'Basic salary' : 'Amount',
        type: FieldType.number,
        required: true,
        initial: kind == SalaryChange.salary ? '${e.basic.round()}' : '',
      ),
      const Field('note', 'Note'),
    ],
    validate: (v) {
      final amount = double.tryParse(v['amount']!);
      if (amount == null || !amount.isFinite || amount <= 0) return 'Enter an amount greater than zero.';
      if (kind != SalaryChange.salary && (v['note'] ?? '').trim().isEmpty) return 'Enter a reason for this adjustment.';
      return null;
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
    onSubmit: (v) async {
      final amount=double.parse(v['amount']!);
      String? error;
      if(kind==SalaryChange.salary) { error=await state.savePayroll(e,basic:amount); }
      else { error=await state.addPayrollAdjustment(e,isBonus:kind==SalaryChange.bonus,amount:amount,reason:v['note']??''); }
      toast(error ?? '$label saved to Turso for ${e.name}');
    },
  );
}

void decideLeave(
  BuildContext context,
  AppState state,
  LeaveRequest l,
  String status,
) {
  final approve = status == 'Approved';
  final days = l.daysWithHolidays(state.holidayKeys, weekendDays: state.weekendDays);
  confirmDialog(
    context,
    title: approve ? 'Approve leave request?' : 'Reject leave request?',
    message:
        '${l.name}, $days day(s) of ${l.type.toLowerCase()} leave.${approve ? '\n${state.leaveImpact(l)}' : ''}',
    confirmLabel: approve ? 'Approve' : 'Reject',
    danger: !approve,
    onConfirm: () async {
      final error = await state.reviewLeave(l, status);
      toast(error ?? 'Leave request ${status.toLowerCase()}');
    },
  );
}
