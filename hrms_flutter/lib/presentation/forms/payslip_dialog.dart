import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/dialogs.dart';
import '../../domain/entities/employee.dart';

void payslipDialog(BuildContext context, Employee e) {
  final tax = (e.deductions * .6).roundToDouble();
  Widget section(String title, List<(String, double)> lines) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.background,
            padding: const EdgeInsets.all(8),
            child: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          for (final (k, v) in lines)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                children: [Expanded(child: Text(k)), Text(money(v))],
              ),
            ),
        ],
      );

  showDialog<void>(
    context: context,
    builder: (c) => AppDialog(
      title: 'Payslip preview',
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(c),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: () => toast('Printing is not connected yet'),
          child: const Text('Print'),
        ),
      ],
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFFD5DCE9)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Row(
              children: [
                Expanded(
                  child: Text(
                    'HRMS\n[Company legal name and address]',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'Payslip\nNovember 2026',
                  textAlign: TextAlign.end,
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const Divider(thickness: 3, color: AppColors.primary),
            DetailGrid([
              ('Employee', e.name),
              ('Employee ID', e.id),
              ('Department', e.department),
              ('Position', e.position),
            ]),
            const SizedBox(height: 14),
            section('Earnings', [
              ('Basic salary', e.basic),
              ('Bonuses', e.bonus),
              ('Overtime', e.overtime),
            ]),
            section('Deductions', [
              ('Tax', tax),
              ('Insurance', e.deductions - tax),
            ]),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Net salary',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    money(e.net),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
