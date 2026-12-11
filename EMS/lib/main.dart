import 'package:flutter/material.dart';
import 'package:ems/features/auth/presentation/pages/splash_screen.dart';
import 'package:ems/features/notifications/presentation/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) => const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: SplashScreen(),
      );
}
