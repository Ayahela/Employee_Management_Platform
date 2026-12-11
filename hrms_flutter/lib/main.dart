import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/common.dart';
import 'presentation/layout/app_page.dart';
import 'presentation/layout/app_shell.dart';
import 'presentation/state/app_scope.dart';
import 'presentation/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HrmsApp());
}

class HrmsApp extends StatefulWidget {
  const HrmsApp({super.key});

  @override
  State<HrmsApp> createState() => _HrmsAppState();
}

class _HrmsAppState extends State<HrmsApp> {
  late final AppState _state = AppState.create();

  @override
  void initState() {
    super.initState();
    _state.load();
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: _state,
      child: MaterialApp(
        title: 'HRMS',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        scaffoldMessengerKey: messengerKey,
        initialRoute: AppPage.dashboard.route,
        onGenerateInitialRoutes: (route) => [_route(RouteSettings(name: route))],
        onGenerateRoute: _route,
      ),
    );
  }

  Route<void> _route(RouteSettings settings) {
    final page = AppPage.fromRoute(settings.name);
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => AppShell(page: page),
    );
  }
}
