import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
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
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: const _AuthGate(),
      );
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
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
          return HamsatSupabase.currentSession == null
              ? const AuthScreen()
              : const HomeScreen();
        },
      );
}
