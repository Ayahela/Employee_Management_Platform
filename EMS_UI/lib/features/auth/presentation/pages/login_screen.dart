import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
import 'package:ems/core/theme/app_fonts.dart';
import 'package:ems/core/navigation/app_navigation.dart';
import 'package:ems/core/session.dart';
import 'package:ems/shared/presentation/widgets/app_background.dart';
import 'package:ems/shared/presentation/widgets/glass_button.dart';
import 'package:ems/features/employee/presentation/pages/main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _msg(String t) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _login() async {
    if (_email.text.trim().isEmpty || _pass.text.isEmpty) {
      _msg('Enter your email and password.');
      return;
    }
    setState(() => _loading = true);
    try {
      final user = await AppServices.loginEmployee.call(_email.text, _pass.text);
      if (!mounted) return;
      if (user == null) {
        _msg('Wrong email or password.');
      } else if (user['role'] != 'employee') {
        _msg('This is not an employee account.');
      } else {
        Session.user = user;
        await Session.persist();
        if (!mounted) return;
        context.pushReplace(const MainShell());
      }
    } catch (e) {
      debugPrint('LOGIN ERROR: $e'); // shown in the Run/Debug console
      if (mounted) _msg('Connection problem. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController c, {
    bool obscure = false,
    required IconData icon,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 2, bottom: 7),
              child: Text(
                label.toUpperCase(),
                style: const TextStyle(
                  fontFamily: AppFonts.mono,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.4,
                  color: AppColors.grey,
                ),
              ),
            ),
            TextField(
              controller: c,
              obscureText: obscure,
              keyboardType: obscure ? null : TextInputType.emailAddress,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.ink,
              ),
              decoration: InputDecoration(
                hintText: label,
                prefixIcon: Icon(icon, size: 18, color: AppColors.grey),
                prefixIconConstraints: const BoxConstraints(minWidth: 44),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => AppBackground(
        showBack: false,
        child: Center(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    decoration: const BoxDecoration(
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(color: Color(0x260B1B2E), blurRadius: 22, offset: Offset(0, 10)),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Image.asset(
                        'images/app_icon_1024.png',
                        width: 72,
                        height: 72,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Welcome back',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.6,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Sign in to your employee workspace',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.grey),
                ),
                const SizedBox(height: 30),
                _field('Email', _email, icon: Icons.alternate_email_rounded),
                _field('Password', _pass, obscure: true, icon: Icons.lock_outline_rounded),
                const SizedBox(height: 12),
                _loading
                    ? const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : GlassButton('Sign in', onTap: _login),
                const SizedBox(height: 22),
                const Center(
                  child: Text(
                    'COMPANY DIRECTORY  ·  v1.0',
                    style: TextStyle(
                      fontFamily: AppFonts.mono,
                      fontSize: 9,
                      letterSpacing: 1.8,
                      color: AppColors.grey,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
