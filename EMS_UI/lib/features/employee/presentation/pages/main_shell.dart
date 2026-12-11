import 'package:ems/app/di/app_services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/core/state/tab_reload.dart';
import 'package:ems/core/session.dart';
import 'package:ems/core/state/punch_state.dart';
import 'package:ems/shared/presentation/widgets/bottom_nav_bar.dart';
import 'package:ems/features/auth/presentation/pages/login_screen.dart';
import 'package:ems/features/attendance/presentation/pages/attendance_history.dart';
import 'package:ems/features/dashboard/presentation/pages/employee_home.dart';
import 'package:ems/features/leave/presentation/pages/leave_screen.dart';
import 'package:ems/features/notifications/presentation/pages/notifications_history_screen.dart';
import 'package:ems/features/profile/presentation/pages/profile_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _i = 0;
  int _unreadNotifications = 0;
  Timer? _notificationTimer;

  final _pages = const [
    EmployeeHome(),
    LeaveScreen(),
    AttendanceHistory(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    currentTab.value = 0;
    _updateUnreadCount();
    _syncNotifications();
    _notificationTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _syncNotifications();
    });
  }

  Future<void> _updateUnreadCount() async {
    try {
      final count = await AppServices.notifications.getUnreadCount();
      if (mounted) setState(() => _unreadNotifications = count);
    } catch (e) {
      debugPrint('UNREAD NOTIFICATIONS ERROR: $e');
    }
  }

  Future<void> _syncNotifications() async {
    try {
      await AppServices.notifications.syncNewNotifications();
      await _updateUnreadCount();
    } catch (e) {
      debugPrint('NOTIFICATION SYNC ERROR: $e');
    }
  }

  @override
  void dispose() {
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _select(int i) {
    setState(() => _i = i);
    currentTab.value = i;
    _updateUnreadCount();
  }

  void _openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsHistoryScreen()),
    ).then((_) => _updateUnreadCount());
  }

  Future<void> _signOut() async {
    await Session.clear();
    if (!mounted) return;
    context.pushReplace(const LoginScreen());
  }

  Widget _barButton({
    required IconData icon,
    VoidCallback? onTap,
    int badge = 0,
    String? tooltip,
  }) =>
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Tooltip(
          message: tooltip ?? '',
          child: Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.line),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(icon, size: 19, color: AppColors.inkSoft),
                    if (badge > 0)
                      Positioned(
                        right: 5,
                        top: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          constraints: const BoxConstraints(minWidth: 13),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            '$badge',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppFonts.mono,
                              fontSize: 8,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    extendBody: true,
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
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 2),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.asset(
                      'images/app_icon_1024.png',
                      width: 24,
                      height: 24,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const Spacer(),
                  _barButton(
                    icon: Icons.notifications_none_rounded,
                    badge: _unreadNotifications,
                    tooltip: 'Notifications',
                    onTap: _openNotifications,
                  ),
                  _barButton(
                    icon: Icons.logout_rounded,
                    tooltip: 'Sign out',
                    onTap: _signOut,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: IndexedStack(index: _i, children: _pages),
              ),
            ),
          ],
        ),
      ),
    ),
    bottomNavigationBar: ValueListenableBuilder<Color>(
      valueListenable: punchState.color,
      builder: (_, color, child1) => ValueListenableBuilder<bool>(
        valueListenable: punchState.enabled,
        builder: (_, enabled, child2) => ValueListenableBuilder<bool>(
          valueListenable: punchState.busy,
          builder: (_, busy, child3) => AppBottomNav(
            index: _i,
            onTap: _select,
            onCenterTap: punchState.onPunch,
            centerColor: color,
            centerEnabled: enabled,
            centerBusy: busy,
          ),
        ),
      ),
    ),
  );
}
