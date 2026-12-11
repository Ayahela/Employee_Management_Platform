import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

class Pill extends StatelessWidget {
  final String text;
  final bool left;
  final Widget? trailing;
  final Color? color;
  const Pill(this.text,
      {super.key, this.left = false, this.trailing, this.color});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 5),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: color ?? AppColors.lightGrey,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(children: [
      Expanded(
        child: Text(text,
            textAlign: left ? TextAlign.left : TextAlign.center,
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                fontSize: 14)),
      ),
      if (trailing != null) trailing!,
    ]),
  );
}