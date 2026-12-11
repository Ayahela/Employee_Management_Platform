import 'package:ems/features/profile/domain/entities/employee_profile.dart';
import 'package:ems/features/attendance/domain/entities/attendance_entities.dart';
import 'package:ems/features/payroll/domain/entities/payroll_models.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/payroll/presentation/services/pdf_payslip_service.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/avatar.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';
import 'package:ems/shared/presentation/widgets/navy_panel.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';
import 'package:ems/features/attendance/presentation/pages/absence_screen.dart';
import 'package:ems/features/payroll/presentation/pages/deductions_screen.dart';
import 'package:ems/features/documents/presentation/widgets/documents_card.dart';
import 'package:ems/features/holidays/presentation/pages/holidays_screen.dart';
import 'package:ems/features/payroll/presentation/pages/monthly_payroll_details_screen.dart';
import 'package:ems/features/employee/presentation/pages/org_structure_screen.dart';
import 'package:ems/features/payroll/presentation/pages/salary_history_screen.dart';

class EmployeeInfo extends StatefulWidget {
  const EmployeeInfo({super.key});

  @override
  State<EmployeeInfo> createState() => _EmployeeInfoState();
}

class _EmployeeInfoState extends State<EmployeeInfo>
    with TabReload<EmployeeInfo> {
  @override
  int get tabIndex => 3;

  Map<String, dynamic>? _user;
  Profile? _profile;
  MonthSummary _summary = const MonthSummary(0, 0, 0);
  Salary? _salary;
  PayrollRecord? _payrollRecord;
  String _currency = 'USD';
  bool _loading = true;
  String? _error;

  @override
  Future<void> reload() async {
    try {
      final user = await AppServices.getEmployeeUser.call(Session.userId);
      final profile = await AppServices.getEmployeeProfile(Session.userId);
      final summary = await AppServices.attendance.summary();
      final salary = await AppServices.payroll.salary();
      final payrollRecord = await AppServices.payroll.getMonthlyPayrollDetails();
      final currency = await AppServices.employee.currency();
      if (!mounted) return;
      setState(() {
        _user = user;
        _profile = profile;
        _summary = summary;
        _salary = salary;
        _payrollRecord = payrollRecord;
        _currency = currency;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      debugPrint('PROFILE ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load your data. Check your connection.';
      });
    }
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _editPersonal() async {
    final name = TextEditingController(text: '${_user?['full_name'] ?? ''}');
    final phone = TextEditingController(text: '${_user?['phone'] ?? ''}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Update your information'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Full name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await AppServices.employee.updatePersonalInfo(name.text.trim(), phone.text.trim());
      await reload();
      _msg('Saved');
    } catch (e) {
      debugPrint('UPDATE ERROR: $e');
      _msg('Could not save');
    }
  }

  Widget _show(VoidCallback f) => GlassButton('Show', small: true, quiet: true, onTap: f);

  Future<void> _viewPayslipPdf() async {
    final pr = _payrollRecord;
    final u = _user;
    final p = _profile;
    if (pr == null) return;

    await PdfPayslipService.viewPayslip(
      context,
      pr,
      employeeName: '${u?['full_name'] ?? Session.name}',
      employeeCode: p?.employeeCode ?? 'EMP-${Session.userId}',
      jobTitle: p?.jobTitle ?? '${u?['job_title'] ?? 'Staff'}',
      department: p?.department ?? 'General',
      currency: _currency,
    );
  }

  @override
  Widget build(BuildContext context) {
    final u = _user;
    final p = _profile;
    final s = _salary;
    return AppBackground(
      showBack: false,
      child: _loading
          ? const Center(
              child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            )
          : (_error != null || u == null || s == null)
              ? Center(
                  child: Text(_error ?? 'Could not load your data.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.ink)),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 6, bottom: 20),
                  child: Column(children: [
                    NavyPanel(
                      child: Row(children: [
                        Avatar('${u['full_name'] ?? ''}',
                            photoUrl: '${u['photo_path'] ?? ''}',
                            size: 56,
                            ring: const Color(0x33FFFFFF)),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${u['full_name'] ?? ''}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 17,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${u['job_title'] ?? ''}',
                                style: const TextStyle(
                                  color: Color(0xFFB6C7DB),
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(children: [
                                const Icon(Icons.alternate_email_rounded,
                                    size: 12, color: Color(0xFF8CA3BF)),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    '${u['email'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppFonts.mono,
                                      fontSize: 10,
                                      color: Color(0xFF8CA3BF),
                                    ),
                                  ),
                                ),
                              ]),
                              const SizedBox(height: 3),
                              Row(children: [
                                const Icon(Icons.phone_iphone_rounded,
                                    size: 12, color: Color(0xFF8CA3BF)),
                                const SizedBox(width: 5),
                                Text(
                                  '${u['phone'] ?? ''}',
                                  style: const TextStyle(
                                    fontFamily: AppFonts.mono,
                                    fontSize: 10,
                                    color: Color(0xFF8CA3BF),
                                  ),
                                ),
                              ]),
                            ],
                          ),
                        ),
                        Material(
                          color: const Color(0x1FFFFFFF),
                          borderRadius: BorderRadius.circular(9),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: _editPersonal,
                            child: const SizedBox(
                              width: 34,
                              height: 34,
                              child: Icon(Icons.edit_outlined, color: Colors.white, size: 16),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Column(children: [
                        SectionTitle('${monthName(DateTime.now().month)} ${DateTime.now().year}'),
                        Pill('Attendance: ${_summary.present} Days', left: true),
                        Pill('Absence: ${_summary.absent} Days',
                            left: true,
                            trailing: _show(
                                () => context.push(const AbsenceScreen()))),
                        Pill('Holiday: ${_summary.holidays} Days',
                            left: true,
                            trailing: _show(
                                () => context.push(const HolidaysScreen()))),
                      ]),
                    ),
                    const SizedBox(height: 14),
                    GlassCard(
                      child: Column(children: [
                        const SectionTitle('Payroll & salary'),
                        Pill('Basic salary: ${money(s.basic, _currency)}', left: true),
                        Pill('Bonus: ${money(s.bonus, _currency)}', left: true),
                        Pill('Overtime: ${money(s.overtime, _currency)}', left: true),
                        Pill('Deductions: ${money(s.deductions, _currency)}',
                            left: true,
                            trailing: _show(
                                () => context.push(const DeductionsScreen()))),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryTint06,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.primaryTint16),
                          ),
                          child: Row(children: [
                            const Expanded(child: MonoLabel('Net total')),
                            Text(
                              money(s.net, _currency),
                              style: const TextStyle(
                                fontFamily: AppFonts.mono,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                letterSpacing: -0.3,
                                color: AppColors.ink,
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton('Salary History',
                                  small: true,
                                  quiet: true,
                                  onTap: () => context.push(const SalaryHistoryScreen())),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GlassButton('Monthly Details',
                                  small: true,
                                  quiet: true,
                                  onTap: () => context.push(const MonthlyPayrollDetailsScreen())),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton('View Payslip (PDF)',
                                  small: true,
                                  onTap: _viewPayslipPdf),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GlassButton('Bonus & Deduction Reasons',
                                  small: true,
                                  quiet: true,
                                  onTap: () => context.push(const DeductionsScreen())),
                            ),
                          ],
                        ),
                      ]),
                    ),
                    if (p != null) ...[
                      const SizedBox(height: 14),
                      GlassCard(
                        child: Column(children: [
                          const SectionTitle('My information'),
                          Pill('Employee ID: ${p.employeeCode}', left: true),
                          Pill(
                              'Job title: ${p.jobTitle.isEmpty ? 'Not set' : p.jobTitle}',
                              left: true),
                          Pill('Status: ${p.isActive ? 'Active' : 'Inactive'}',
                              left: true),
                          Pill(
                              'Employment date: ${p.hireDate.isEmpty ? 'Not set' : p.hireDate}',
                              left: true),
                          Pill('Department: ${p.department}', left: true),
                          Pill('Department manager: ${p.departmentManager}',
                              left: true),
                          Pill('Reporting manager: ${p.reportingManager}',
                              left: true),
                          Pill('Team size: ${p.teamSize}', left: true),
                          Pill('Contract: ${p.contractType}', left: true),
                          Pill('Contract expires: ${p.contractExpiry}',
                              left: true),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: GlassButton('View org structure',
                                small: true,
                                quiet: true,
                                onTap: () =>
                                    context.push(const OrgStructureScreen())),
                          ),
                        ]),
                      ),
                    ],
                    const SizedBox(height: 14),
                    const DocumentsCard(),
                  ]),
                ),
    );
  }
}
