import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme.dart';

class HrmsApp extends StatelessWidget {
  const HrmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    return MaterialApp(
      title: 'emflo HRMS',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: state.bootstrapping
          ? const _SplashScreen()
          : state.user == null
              ? const LoginScreen()
              : const HomeShell(),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: kBrandBlue,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.apartment_rounded, color: Colors.white, size: 36),
            ),
            const SizedBox(height: 16),
            const Text('emflo HRMS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
