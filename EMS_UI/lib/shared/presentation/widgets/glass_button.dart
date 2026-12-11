import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';

/// Primary action. Navy gradient, tight radius, mono-spaced label so it reads
/// as a control rather than as body copy.
class GlassButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool small;
  final bool quiet;

  const GlassButton(
    this.text, {
    super.key,
    required this.onTap,
    this.small = false,
    this.quiet = false,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(small ? 10 : 12);
    final label = TextStyle(
      fontFamily: AppFonts.mono,
      fontSize: small ? 10.5 : 12,
      fontWeight: FontWeight.w600,
      letterSpacing: small ? 0.5 : 0.8,
      color: quiet ? AppColors.primary : Colors.white,
      height: 1.25,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: quiet
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
                stops: [0.0, 0.55, 1.0],
              ),
        color: quiet ? AppColors.card : null,
        border: quiet ? Border.all(color: AppColors.line) : null,
        boxShadow: quiet
            ? null
            : const [BoxShadow(color: Color(0x33102244), blurRadius: 12, offset: Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          splashColor: Colors.white.withAlpha(30),
          highlightColor: Colors.white.withAlpha(14),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: small ? 12 : 24,
              vertical: small ? 10 : 14,
            ),
            child: Text(
              text.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: label,
            ),
          ),
        ),
      ),
    );
  }
}
