import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// The deep navy surface reserved for the few panels that carry identity:
/// today's attendance, the profile header, the net-pay block.
///
/// Flat rather than glossy: a ruled ledger texture, one brass hairline along
/// the top edge, and a soft shadow are the only treatments.
class NavyPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool ruled;

  const NavyPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.ruled = true,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
            stops: [0.0, 0.55, 1.0],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x260B1B2E), blurRadius: 20, offset: Offset(0, 12)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              if (ruled)
                Positioned.fill(
                  child: IgnorePointer(child: CustomPaint(painter: const _LedgerRules())),
                ),
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0x1FFFFFFF)),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      );
}

class _LedgerRules extends CustomPainter {
  const _LedgerRules();

  @override
  void paint(Canvas canvas, Size size) {
    final rule = Paint()
      ..color = const Color(0x12FFFFFF)
      ..strokeWidth = 1;
    for (double y = 26; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), rule);
    }
    final brass = Paint()
      ..color = const Color(0x66C8A15A)
      ..strokeWidth = 1.4;
    canvas.drawLine(const Offset(0, 0.8), Offset(size.width, 0.8), brass);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
