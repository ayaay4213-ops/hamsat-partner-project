import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/auth/welcome_intro_screen.dart';
import 'services/hamsat_supabase.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  static const gold = Color(0xFFD4AF37);
  static const background = Color(0xFF120E0A);
  static const surface = Color(0xFF1B1711);
  static const teal = Color(0xFF2D8C82);

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'HAMSAT',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: background,
          colorScheme: const ColorScheme.dark(
            primary: gold,
            secondary: teal,
            surface: surface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: .10)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: gold),
            ),
          ),
          useMaterial3: true,
        ),
        builder: (context, child) => ColoredBox(
          color: background,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child ?? const SizedBox.expand(),
          ),
        ),
        home: const _AuthGate(),
      );
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _loadingIntro = true;
  bool _introSeen = false;

  @override
  void initState() {
    super.initState();
    _loadIntroPreference();
  }

  Future<void> _loadIntroPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _introSeen = preferences.getBool('hamsat_intro_seen_v2') ?? false;
    } catch (_) {
      _introSeen = true;
    }
    if (mounted) setState(() => _loadingIntro = false);
  }

  Future<void> _continueFromIntro() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('hamsat_intro_seen_v2', true);
    } catch (_) {}
    if (mounted) setState(() => _introSeen = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingIntro) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: HamsatApp.gold)),
      );
    }
    if (!_introSeen && HamsatSupabase.currentSession == null) {
      return WelcomeIntroScreen(onContinue: _continueFromIntro);
    }
    return StreamBuilder<AuthState>(
      stream: HamsatSupabase.authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            HamsatSupabase.currentSession == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            ),
          );
        }
        if (snapshot.data?.event == AuthChangeEvent.passwordRecovery) {
          return const PasswordRecoveryScreen();
        }
        return HamsatSupabase.currentSession == null
            ? const AuthScreen()
            : const HomeScreen();
      },
    );
  }
}
