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

class DeductionsScreen extends StatefulWidget {
  const DeductionsScreen({super.key});

  @override
  State<DeductionsScreen> createState() => _DeductionsScreenState();
}

class _DeductionsScreenState extends State<DeductionsScreen> {
  List<BonusDeductionItem> _items = const [];
  String _currency = 'USD';
  bool _loading = true;
  String _selectedTab = 'All'; // "All", "Deductions", "Bonuses"

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await AppServices.payroll.getBonusDeductionReasons();
      final currency = await AppServices.employee.currency();
      if (!mounted) return;
      setState(() {
        _items = items;
        _currency = currency;
        _loading = false;
      });
    } catch (e) {
      debugPrint('DEDUCTIONS ERROR: $e');
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  String _month(String period) {
    final p = period.split('-');
    final m = p.length == 2 ? int.tryParse(p[1]) : null;
    return m == null || m < 1 || m > 12 ? period : '${monthName(m)} ${p[0]}';
  }

  List<BonusDeductionItem> get _filteredList {
    if (_selectedTab == 'Deductions') {
      return _items.where((i) => i.type == 'Deduction').toList();
    } else if (_selectedTab == 'Bonuses') {
      return _items.where((i) => i.type == 'Bonus').toList();
    }
    return _items;
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredList;

    return AppBackground(
      child: GlassCard(
        bordered: true,
        child: Column(children: [
          const SectionTitle('Bonus & Deduction Reasons'),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: ['All', 'Deductions', 'Bonuses'].map((tab) {
              final isSel = _selectedTab == tab;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ChoiceChip(
                  label: Text(tab),
                  selected: isSel,
                  selectedColor: AppColors.primary.withAlpha(60),
                  labelStyle: TextStyle(
                    color: isSel ? AppColors.primary : AppColors.ink,
                    fontWeight: isSel ? FontWeight.w800 : FontWeight.w500,
                    fontSize: 12,
                  ),
                  onSelected: (_) => setState(() => _selectedTab = tab),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : list.isEmpty
                    ? const Center(
                        child: Text('No records recorded.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.grey, fontWeight: FontWeight.w600)))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, i) {
                          final d = list[i];
                          final isBonus = d.type == 'Bonus';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.bg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isBonus
                                    ? AppColors.success.withAlpha(50)
                                    : AppColors.danger.withAlpha(50),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Pill('Month: ${_month(d.period)}', left: true),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isBonus
                                            ? AppColors.success.withAlpha(30)
                                            : AppColors.danger.withAlpha(30),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        d.type,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: isBonus ? AppColors.success : AppColors.danger,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Pill('Amount: ${money(d.amount, _currency)}', left: true),
                                Pill('Reason: ${d.reason}', left: true),
                                const SizedBox(height: 6),
                                GlassButton(
                                  'View Monthly Details & PDF',
                                  small: true,
                                  onTap: () => context.push(MonthlyPayrollDetailsScreen(period: d.period)),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ]),
      ),
    );
  }
}
