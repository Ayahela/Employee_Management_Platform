import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// Portrait with a navy ring, or the initials when there is no picture link.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.photoUrl, this.size = 60, this.ring});
  final String name;
  final String? photoUrl;
  final double size;

  /// Optional ring colour, used when the portrait sits on the navy panel.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
    final initials = parts.isEmpty ? '?' : parts.map((p) => p[0].toUpperCase()).join();
    final url = photoUrl;
    return Container(
      width: size + 6,
      height: size + 6,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ring,
        gradient: ring == null
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryLight, AppColors.primary, AppColors.primaryDark],
              )
            : null,
      ),
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: AppColors.surfaceMuted,
        foregroundImage: url != null && url.startsWith('http') ? NetworkImage(url) : null,
        child: Text(
          initials,
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
            fontSize: size * .32,
            letterSpacing: 0.5,
          ),
        ),
      ),
    );
  }
}
