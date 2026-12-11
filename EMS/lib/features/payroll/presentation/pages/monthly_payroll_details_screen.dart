import 'package:ems/features/profile/domain/entities/employee_profile.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/payroll/domain/entities/payroll_models.dart';
import 'package:ems/features/payroll/presentation/services/pdf_payslip_service.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';

class MonthlyPayrollDetailsScreen extends StatefulWidget {
  final String? period;
  const MonthlyPayrollDetailsScreen({super.key, this.period});

  @override
  State<MonthlyPayrollDetailsScreen> createState() => _MonthlyPayrollDetailsScreenState();
}

class _MonthlyPayrollDetailsScreenState extends State<MonthlyPayrollDetailsScreen> {
  PayrollRecord? _record;
  String _currency = 'USD';
  Map<String, dynamic>? _user;
  Profile? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final record = await AppServices.payroll.getMonthlyPayrollDetails(widget.period);
      final currency = await AppServices.employee.currency();
      final user = await AppServices.getEmployeeUser.call(Session.userId);
      final profile = await AppServices.getEmployeeProfile(Session.userId);

      if (!mounted) return;
      setState(() {
        _record = record;
        _currency = currency;
        _user = user;
        _profile = profile;
        _loading = false;
      });
    } catch (e) {
      debugPrint('MonthlyPayrollDetails error: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load monthly payroll details.';
      });
    }
  }

  String _formatPeriod(String period) {
    final p = period.split('-');
    if (p.length == 2) {
      final m = int.tryParse(p[1]);
      if (m != null && m >= 1 && m <= 12) {
        return '${monthName(m)} ${p[0]}';
      }
    }
    return period;
  }

  Future<void> _viewPdf() async {
    final r = _record;
    final u = _user;
    final p = _profile;
    if (r == null) return;

    await PdfPayslipService.viewPayslip(
      context,
      r,
      employeeName: '${u?['full_name'] ?? Session.name}',
      employeeCode: p?.employeeCode ?? 'EMP-${Session.userId}',
      jobTitle: p?.jobTitle ?? '${u?['job_title'] ?? 'Staff'}',
      department: p?.department ?? 'General',
      currency: _currency,
    );
  }

  Future<void> _downloadPdf() async {
    final r = _record;
    final u = _user;
    final p = _profile;
    if (r == null) return;

    await PdfPayslipService.downloadPayslip(
      context,
      r,
      employeeName: '${u?['full_name'] ?? Session.name}',
      employeeCode: p?.employeeCode ?? 'EMP-${Session.userId}',
      jobTitle: p?.jobTitle ?? '${u?['job_title'] ?? 'Staff'}',
      department: p?.department ?? 'General',
      currency: _currency,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _record;

    return AppBackground(
      child: GlassCard(
        bordered: true,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : (r == null || _error != null)
                ? Center(
                    child: Text(_error ?? 'No payroll data available.',
                        style: const TextStyle(color: AppColors.ink)))
                : SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle('Monthly Payroll Details (${_formatPeriod(r.period)})'),
                        
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Net Salary Payable',
                                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(money(r.net, _currency),
                                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
                              const SizedBox(height: 6),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withAlpha(45),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text('Status: ${r.payStatus}',
                                        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                                  ),
                                  if (r.payoutDate.isNotEmpty) ...[
                                    const SizedBox(width: 8),
                                    Text('Payout Date: ${r.payoutDate}',
                                        style: const TextStyle(color: Colors.white70, fontSize: 11)),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Earnings Section
                        const Text('Earnings', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 15)),
                        const SizedBox(height: 6),
                        Pill('Basic Salary: ${money(r.basic, _currency)}', left: true),
                        Pill('Bonus: ${money(r.bonus, _currency)}', left: true),
                        if (r.bonusReason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 8),
                            child: Text('💡 Reason: ${r.bonusReason}',
                                style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
                          ),
                        Pill('Overtime Payment (${r.overtimeHours.toStringAsFixed(1)} hrs): ${money(r.overtime, _currency)}', left: true),
                        const SizedBox(height: 12),

                        // Deductions Section
                        const Text('Deductions', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, fontSize: 15)),
                        const SizedBox(height: 6),
                        Pill('Total Deductions: ${money(r.deductions, _currency)}', left: true, color: AppColors.danger.withAlpha(30)),
                        if (r.deductionReason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(left: 12, bottom: 8),
                            child: Text('⚠️ Reason: ${r.deductionReason}',
                                style: const TextStyle(fontSize: 12, color: AppColors.danger, fontWeight: FontWeight.w600)),
                          ),
                        const SizedBox(height: 14),

                        // PDF Payslip Actions
                        Row(
                          children: [
                            Expanded(
                              child: GlassButton('View Payslip (PDF)', small: true, onTap: _viewPdf),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: GlassButton('Download PDF', small: true, onTap: _downloadPdf),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                    ),
                  ),
      ),
    );
  }
}
