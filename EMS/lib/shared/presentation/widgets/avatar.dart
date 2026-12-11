import 'package:ems/features/profile/domain/entities/employee_profile.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

/// Profile picture, or the initials when there is no picture link.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.photoUrl, this.size = 60});
  final String name;
  final String? photoUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).take(2);
    final initials = parts.isEmpty ? '?' : parts.map((p) => p[0].toUpperCase()).join();
    final url = photoUrl;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primary.withAlpha(40),
      foregroundImage: url != null && url.startsWith('http') ? NetworkImage(url) : null,
      child: Text(initials, style: TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w900, fontSize: size * .36)),
    );
  }
}
