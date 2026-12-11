import 'dart:async';
import 'package:flutter/material.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/features/auth/presentation/pages/login_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer(const Duration(seconds: 2), () {
      if (mounted) context.pushReplace(const LoginScreen());
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B171D),
      body: SizedBox.expand(
        child: Image.asset(
          'images/logo.jpg',
          fit: BoxFit.cover, // fills the whole screen
        ),
      ),
    );
  }
}