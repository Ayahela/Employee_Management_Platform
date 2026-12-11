import 'package:ems/app/di/app_services.dart';
import 'package:flutter/material.dart';
import 'package:ems/core/theme/app_colors.dart';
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
        context.pushReplace(const MainShell());
      }
    } catch (e) {
      debugPrint('LOGIN ERROR: $e'); // shown in the Run/Debug console
      if (mounted) _msg('Connection problem. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(String hint, TextEditingController c, {bool obscure = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: TextField(
          controller: c,
          obscureText: obscure,
          keyboardType: obscure ? null : TextInputType.emailAddress,
          textAlign: TextAlign.center,
          style: const TextStyle(
              fontWeight: FontWeight.w800, color: AppColors.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
                fontWeight: FontWeight.w800, color: AppColors.grey),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 18),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(40),
                borderSide: BorderSide.none),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => AppBackground(
        showBack: false,
        child: Center(
          child: SingleChildScrollView(
            child: Column(children: [
              _field('Email', _email),
              _field('Password', _pass, obscure: true),
              const SizedBox(height: 20),
              _loading
                  ? const CircularProgressIndicator(color: AppColors.primary)
                  : GlassButton('Login', onTap: _login),
            ]),
          ),
        ),
      );
}
