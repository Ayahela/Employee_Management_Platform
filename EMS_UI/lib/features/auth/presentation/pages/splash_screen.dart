import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/features/auth/presentation/pages/login_screen.dart';
import 'package:ems/app/di/app_services.dart';
import 'package:ems/core/session.dart';
import 'package:ems/features/employee/presentation/pages/main_shell.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    try {
      final savedId = await Session.savedUserId();
      if (savedId != null) {
        final user = await AppServices.getEmployeeUser(savedId);
        if (user != null && user['role'] == 'employee') {
          Session.user = user;
          if (mounted) context.pushReplace(const MainShell());
          return;
        }
      }
    } catch (e) {
      debugPrint('SESSION RESTORE ERROR: $e');
    }
    await Session.clear();
    if (mounted) context.pushReplace(const LoginScreen());
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navyDeep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryLight, AppColors.primary, AppColors.navyDeep],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // The same mark the native launch screen shows, at the same size, so
              // the system splash and this screen read as one continuous screen.
              Image.asset(
                'images/logo_mark.png',
                width: 128,
                height: 128,
                filterQuality: FilterQuality.high,
              ),
              const SizedBox(height: 30),
              const Text(
                'EMPLOYEE MANAGEMENT',
                style: TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 3.4,
                  color: Color(0xFFA9BDD6),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: 40,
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
}
