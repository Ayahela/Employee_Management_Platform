import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/utils/format.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/features/payroll/domain/entities/payroll_models.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';
import 'package:ems/features/payroll/presentation/pages/monthly_payroll_details_screen.dart';

class SalaryHistoryScreen extends StatefulWidget {
  const SalaryHistoryScreen({super.key});

  @override
  State<SalaryHistoryScreen> createState() => _SalaryHistoryScreenState();
}

class _SalaryHistoryScreenState extends State<SalaryHistoryScreen> {
  List<PayrollRecord> _history = const [];
  String _currency = 'USD';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await AppServices.payroll.getSalaryHistory();
    final currency = await AppServices.employee.currency();
    if (!mounted) return;
    setState(() {
      _history = history;
      _currency = currency;
      _loading = false;
    });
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

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: GlassCard(
        bordered: true,
        child: Column(
          children: [
            const SectionTitle('Salary History'),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _history.isEmpty
                      ? const Center(
                          child: Text('No salary history found.',
                              style: TextStyle(color: AppColors.grey, fontWeight: FontWeight.w600)))
                      : ListView.builder(
                          itemCount: _history.length,
                          itemBuilder: (_, i) {
                            final r = _history[i];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.bg,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.card, width: 1.5),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(_formatPeriod(r.period),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.ink)),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppColors.success.withAlpha(35),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(r.payStatus,
                                            style: const TextStyle(
                                                fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.success)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Pill('Basic: ${money(r.basic, _currency)}', left: true),
                                  Pill('Bonus: ${money(r.bonus, _currency)}', left: true),
                                  Pill('Overtime: ${money(r.overtime, _currency)}', left: true),
                                  Pill('Deductions: ${money(r.deductions, _currency)}', left: true),
                                  Pill('Net Total: ${money(r.net, _currency)}',
                                      left: true, color: AppColors.primary.withAlpha(45)),
                                  const SizedBox(height: 8),
                                  GlassButton(
                                    'View Monthly Details & PDF',
                                    small: true,
                                    onTap: () => context.push(MonthlyPayrollDetailsScreen(period: r.period)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
