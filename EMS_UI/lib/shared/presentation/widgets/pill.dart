import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// A data row: label on the left, optional control on the right. Used inside
/// the detail cards instead of a table so long labels still breathe.
class Pill extends StatelessWidget {
  final String text;
  final bool left;
  final Widget? trailing;
  final Color? color;

  const Pill(this.text, {super.key, this.left = false, this.trailing, this.color});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: color ?? AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color == null ? AppColors.line : const Color(0x14000000)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                textAlign: left ? TextAlign.left : TextAlign.center,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      );
}
