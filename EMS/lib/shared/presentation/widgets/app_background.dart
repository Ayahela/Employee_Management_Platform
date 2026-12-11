import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/shared/presentation/widgets/back_pill.dart';

/// Page frame. Shows a green Back button when the page was opened from another page.
class AppBackground extends StatelessWidget {
  final Widget child;
  final bool showBack;
  const AppBackground({super.key, required this.child, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final canGoBack = showBack && Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (canGoBack) ...const [
              Align(alignment: Alignment.centerLeft, child: BackPill()),
              SizedBox(height: 10),
            ],
            Expanded(child: child),
          ]),
        ),
      ),
    );
  }
}
