import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'data/backend.dart';
import 'data/demo_backend.dart';
import 'data/firebase_backend.dart';
import 'firebase_env.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final Backend backend;
  if (FirebaseEnv.isConfigured) {
    await Firebase.initializeApp(options: FirebaseEnv.options);
    backend = FirebaseBackend();
  } else {
    backend = DemoBackend();
  }
  runApp(CarRentalApp(state: AppState(backend)));
}

class CarRentalApp extends StatelessWidget {
  const CarRentalApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: MaterialApp(
      title: 'Car Rental',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      // The design is a phone layout, so keep it phone-width on big screens.
      builder: (context, child) => ColoredBox(
        color: AppColors.nav,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: child,
          ),
        ),
      ),
      home: const _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    if (!state.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return state.user == null ? const AuthScreen() : const MainShell();
  }
}
