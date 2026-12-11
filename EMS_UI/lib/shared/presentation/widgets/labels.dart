import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';

/// Small uppercase mono caption. The connective tissue of every screen.
class MonoLabel extends StatelessWidget {
  final String text;
  final Color color;
  final double size;
  final double tracking;

  const MonoLabel(
    this.text, {
    super.key,
    this.color = AppColors.grey,
    this.size = 9.5,
    this.tracking = 1.3,
  });

  @override
  Widget build(BuildContext context) => Text(
        text.toUpperCase(),
        style: TextStyle(
          fontFamily: AppFonts.mono,
          fontSize: size,
          fontWeight: FontWeight.w500,
          letterSpacing: tracking,
          color: color,
        ),
      );
}

/// Squared-off status chip. A record label, not a bubble.
class StatusPill extends StatelessWidget {
  final String text;
  final Color color;
  const StatusPill(this.text, {super.key, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withAlpha(22),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withAlpha(52)),
        ),
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontFamily: AppFonts.mono,
            fontSize: 9,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
            color: color,
          ),
        ),
      );
}

/// Page heading: title, optional supporting line, optional trailing control.
class PageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const PageHeader(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppFonts.sans,
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.5,
                    color: AppColors.ink,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.grey),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ],
        ],
      );
}
