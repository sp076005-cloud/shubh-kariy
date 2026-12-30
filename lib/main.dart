import 'package:material_ui/material_ui.dart';

import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'screens/onboarding_screen.dart';
import 'services/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ShubhKariyApp());
}

class ShubhKariyApp extends StatefulWidget {
  const ShubhKariyApp({super.key});

  @override
  State<ShubhKariyApp> createState() => _ShubhKariyAppState();
}

class _ShubhKariyAppState extends State<ShubhKariyApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.addListener(_onStateChanged);
    _state.init();
  }

  void _onStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Shubh Kariy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _state.darkMode ? ThemeMode.dark : ThemeMode.light,
      home: !_state.loaded
          ? Scaffold(
              backgroundColor: AppTheme.emeraldDark,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/images/shubh_logo.png',
                        width: 128,
                        height: 128,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const CircularProgressIndicator(
                      color: AppTheme.saffronWarm,
                    ),
                  ],
                ),
              ),
            )
          : !_state.onboardingDone
              ? OnboardingScreen(state: _state)
              : !_state.isLoggedIn
                  ? AuthScreen(state: _state)
                  : MainShell(state: _state),
    );
  }
}
