import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// Green back button shown at the top of pages that were opened from another page.
class BackPill extends StatelessWidget {
  const BackPill({super.key});

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.primary,
        elevation: 3,
        shadowColor: AppColors.primary.withAlpha(110),
        borderRadius: BorderRadius.circular(30),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: () => Navigator.maybePop(context),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.arrow_back_rounded, color: Colors.white, size: 20),
              SizedBox(width: 6),
              Text('Back', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ),
        ),
      );
}
