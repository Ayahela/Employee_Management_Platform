import 'package:ems/app/di/app_services.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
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

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.bg,
    extendBody: true,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Stack(
                  children: [
                    IconButton(
                      tooltip: 'Notifications History',
                      onPressed: _openNotifications,
                      icon: const Icon(
                        Icons.notifications_outlined,
                        color: AppColors.primary,
                        size: 26,
                      ),
                    ),
                    if (_unreadNotifications > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$_unreadNotifications',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
                IconButton(
                  tooltip: 'Sign out',
                  onPressed: () {
                    Session.clear();
                    context.pushReplace(const LoginScreen());
                  },
                  icon: const Icon(Icons.logout_rounded,
                      color: AppColors.danger),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: IndexedStack(index: _i, children: _pages),
            ),
          ),
        ],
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
