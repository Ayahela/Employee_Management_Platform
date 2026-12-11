import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/shared/presentation/widgets/back_pill.dart';

/// Page frame shared by every screen: paper backdrop with a slow vertical
/// gradient, a fixed gutter, and the back control when the page was pushed.
class AppBackground extends StatelessWidget {
  final Widget child;
  final bool showBack;
  const AppBackground({super.key, required this.child, this.showBack = true});

  @override
  Widget build(BuildContext context) {
    final canGoBack = showBack && Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bg, AppColors.bgBottom],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (canGoBack) ...const [
                  Align(alignment: Alignment.centerLeft, child: BackPill()),
                  SizedBox(height: 12),
                ],
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
