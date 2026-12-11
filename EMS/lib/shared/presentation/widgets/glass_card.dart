import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

class GlassCard extends StatelessWidget {
  final Widget child;
  final bool bordered;
  const GlassCard({super.key, required this.child, this.bordered = false});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(22),
      border: bordered
          ? Border.all(color: AppColors.primary.withAlpha(120), width: 1.5)
          : null,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withAlpha(10),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: child,
  );
}