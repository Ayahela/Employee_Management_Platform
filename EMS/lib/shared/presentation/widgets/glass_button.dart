import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

class GlassButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool small;
  const GlassButton(this.text,
      {super.key, required this.onTap, this.small = false});

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(30),
    onTap: onTap,
    child: Container(
      padding: EdgeInsets.symmetric(
          horizontal: small ? 16 : 32, vertical: small ? 10 : 14),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withAlpha(60),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Text(text,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.white,
              fontSize: small ? 13 : 16)),
    ),
  );
}