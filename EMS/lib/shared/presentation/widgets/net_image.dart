import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

class NetImage extends StatelessWidget {
  final String url;
  final IconData fallback;
  final double size;
  final bool circle;
  const NetImage(this.url,
      {super.key, required this.fallback, this.size = 80, this.circle = false});

  @override
  Widget build(BuildContext context) {
    final img = Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.cover,
      loadingBuilder: (c, child, p) => p == null
          ? child
          : SizedBox(
              width: size,
              height: size,
              child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2))),
      errorBuilder: (_, __, ___) =>
          Icon(fallback, size: size, color: AppColors.ink),
    );
    return circle ? ClipOval(child: img) : img;
  }
}
