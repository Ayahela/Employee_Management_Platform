import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';

/// Bottom navigation with the punch clock in the middle.
///
/// The active tab is marked by a brass rule under the label rather than by a
/// filled pill, so the bar stays flat and the centre control keeps the focus.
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
    this.centerColor = AppColors.primary,
    this.centerBusy = false,
    this.centerEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final items = const [
      (Icons.grid_view_rounded, 'Home'),
      (Icons.event_note_rounded, 'Leave'),
      (Icons.schedule_rounded, 'Attendance'),
      (Icons.person_outline_rounded, 'Profile'),
    ];

    Widget navItem(int i) {
      final selected = i == index;
      final color = selected ? AppColors.primary : AppColors.grey;
      return Expanded(
        child: InkWell(
          onTap: () => onTap(i),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(items[i].$1, size: 21, color: color),
                const SizedBox(height: 5),
                Text(
                  items[i].$2.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppFonts.mono,
                    fontSize: 8,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                    color: color,
                  ),
                ),
                const SizedBox(height: 5),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: selected ? 18 : 0,
                  height: 2,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    const barHeight = 74.0;
    const buttonSize = 62.0;
    final overhang = buttonSize / 2 + 10;

    return SizedBox(
      height: barHeight + overhang,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          Container(
            height: barHeight,
            decoration: const BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
              border: Border(top: BorderSide(color: AppColors.line)),
              boxShadow: [
                BoxShadow(color: Color(0x140B1B2E), blurRadius: 18, offset: Offset(0, -6)),
              ],
            ),
            child: Row(
              children: [
                navItem(0),
                navItem(1),
                const SizedBox(width: buttonSize + 10),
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
    final active = enabled && !busy;
    return GestureDetector(
      onTap: active ? onTap : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.card,
          boxShadow: const [
            BoxShadow(color: Color(0x260B1B2E), blurRadius: 16, offset: Offset(0, 8)),
          ],
        ),
        padding: const EdgeInsets.all(4),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: enabled
                  ? [Color.lerp(color, Colors.white, .18)!, color, Color.lerp(color, Colors.black, .30)!]
                  : [AppColors.grey, AppColors.inkSoft],
            ),
          ),
          child: Center(
            child: busy
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                  )
                : Icon(Icons.fingerprint_rounded, color: Colors.white, size: size * 0.46),
          ),
        ),
      ),
    );
  }
}
