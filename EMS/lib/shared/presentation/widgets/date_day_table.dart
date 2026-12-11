import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/pill.dart';
import 'package:ems/shared/presentation/widgets/section_title.dart';

/// Simple table page: a title, a header row and one row per record.
class DateDayTable extends StatelessWidget {
  final String title;
  final List<List<String>> rows;
  final List<String> headers;
  final bool loading;
  final String emptyText;

  const DateDayTable(
    this.title,
    this.rows, {
    super.key,
    this.headers = const ['Date', 'Day'],
    this.loading = false,
    this.emptyText = 'No records yet.',
  });

  Widget _row(List<String> cells, {Color? color}) => Row(children: [
        for (var i = 0; i < cells.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: Pill(cells[i], color: color)),
        ],
      ]);

  @override
  Widget build(BuildContext context) => AppBackground(
        child: GlassCard(
          child: Column(children: [
            SectionTitle(title),
            _row(headers, color: AppColors.primary.withAlpha(45)),
            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : rows.isEmpty
                      ? Center(child: Text(emptyText, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.grey, fontWeight: FontWeight.w600)))
                      : ListView(children: [for (final r in rows) _row(r)]),
            ),
          ]),
        ),
      );
}
