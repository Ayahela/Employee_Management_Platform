import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/empty_state.dart';
import 'package:ems/shared/presentation/widgets/glass_card.dart';
import 'package:ems/shared/presentation/widgets/labels.dart';

/// Simple record table: a heading, a header rule, then one line per record.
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

  Widget _row(List<String> cells, {bool header = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              Expanded(
                flex: (cells.length > 2 && i == cells.length - 1) ? 2 : 1,
                child: Text(
                  header ? cells[i].toUpperCase() : cells[i],
                  textAlign: i == 0 ? TextAlign.left : TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: header
                      ? const TextStyle(
                          fontFamily: AppFonts.mono,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.1,
                          color: AppColors.grey,
                        )
                      : const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.ink,
                        ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AppBackground(
        child: GlassCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
          child: Column(
            children: [
              PageHeader(title),
              const SizedBox(height: 14),
              _row(headers, header: true),
              const Divider(height: 1, color: AppColors.line),
              Expanded(
                child: loading
                    ? const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : rows.isEmpty
                        ? EmptyState(emptyText)
                        : ListView.separated(
                            padding: const EdgeInsets.only(top: 2),
                            itemCount: rows.length,
                            separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.line),
                            itemBuilder: (_, i) => _row(rows[i]),
                          ),
              ),
            ],
          ),
        ),
      );
}
