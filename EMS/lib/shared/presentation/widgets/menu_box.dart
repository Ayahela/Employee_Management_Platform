import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// البوكس الكبير (أيقونة + اسم) في الـ Main page والـ Dashboard
class MenuBox extends StatelessWidget {
  final Widget icon;
  final String text;
  final VoidCallback onTap;
  const MenuBox(this.icon, this.text, {super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(32),
        child: Container(
          height: 150,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(60),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white54),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            icon,
            const SizedBox(height: 8),
            Text(text,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                    fontSize: 17)),
          ]),
        ),
      );
}
