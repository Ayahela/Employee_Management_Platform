import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';

class AppBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback? onCenterTap;
  final Color centerColor;
  final bool centerBusy;
  final bool centerEnabled;

  const AppBottomNav({
    super.key,
    required this.index,
    required this.onTap,
    this.onCenterTap,
    this.centerColor = const Color(0xFF4F46E5),
    this.centerBusy = false,
    this.centerEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.home_rounded, 'Home'),
      (Icons.event_busy_rounded, 'Leave'),
      (Icons.access_time_rounded, 'Attendance'),
      (Icons.person_rounded, 'Profile'),
    ];

    Widget navItem(int i) => InkWell(
      onTap: () => onTap(i),
      borderRadius: BorderRadius.circular(30),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(items[i].$1,
              color: i == index ? AppColors.primary : AppColors.grey),
          const SizedBox(height: 4),
          Text(items[i].$2,
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: i == index ? AppColors.primary : AppColors.grey)),
        ]),
      ),
    );

    const barHeight = 72.0;
    const buttonSize = 64.0;
    final overhang = buttonSize / 2 + 8;

    return SizedBox(
      height: barHeight + overhang,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            height: barHeight,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: AppColors.card,
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withAlpha(15),
                    blurRadius: 12,
                    offset: const Offset(0, -3)),
              ],
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(22)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                navItem(0),
                navItem(1),
                const SizedBox(width: buttonSize),
                navItem(2),
                navItem(3),
              ],
            ),
          ),
          Positioned(
            top: 0,
            child: _CenterFingerprintButton(
              size: buttonSize,
              color: centerColor,
              busy: centerBusy,
              enabled: centerEnabled && onCenterTap != null,
              onTap: onCenterTap,
            ),
          ),
        ],
      ),
    );
  }
}

class _CenterFingerprintButton extends StatelessWidget {
  const _CenterFingerprintButton({
    required this.size,
    required this.color,
    required this.busy,
    required this.enabled,
    this.onTap,
  });

  final double size;
  final Color color;
  final bool busy;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled && !busy ? onTap : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 4),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color,
              Color.lerp(color, Colors.black, .28)!,
            ],
          ),
          boxShadow: [
            BoxShadow(
                color: color.withAlpha(120),
                blurRadius: 18,
                offset: const Offset(0, 8)),
          ],
        ),
        child: Center(
          child: busy
              ? const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
                strokeWidth: 3, color: Colors.white),
          )
              : Icon(Icons.fingerprint, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
  }
}