import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// The standard surface: white paper, a one pixel edge, and almost no shadow.
/// Depth is carried by the border rather than by blur, which keeps dense
/// screens (payroll, attendance) calm.
class GlassCard extends StatelessWidget {
  final Widget child;
  final bool bordered;
  final bool clip;
  final EdgeInsetsGeometry padding;

  const GlassCard({
    super.key,
    required this.child,
    this.bordered = false,
    this.clip = false,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        clipBehavior: clip ? Clip.antiAlias : Clip.none,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: bordered ? AppColors.primaryTint16 : AppColors.line,
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x0A0B1B2E), blurRadius: 2, offset: Offset(0, 1)),
          ],
        ),
        child: child,
      );
}
