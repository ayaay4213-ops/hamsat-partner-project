import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../home/presentation/hamsat_home_screen.dart';
import 'auth_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<void> _initialization = HamsatSupabase.initialize();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupError(message: snapshot.error.toString());
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _StartupLoading();
        }

        return StreamBuilder<AuthState>(
          stream: HamsatSupabase.client.auth.onAuthStateChange,
          builder: (context, authSnapshot) {
            final session = authSnapshot.data?.session ??
                HamsatSupabase.client.auth.currentSession;
            if (session == null) return const AuthScreen();
            return HamsatHomeScreen(session: session);
          },
        );
      },
    );
  }
}

class _StartupLoading extends StatelessWidget {
  const _StartupLoading();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFC9A45C)),
        ),
      );
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'تعذّر تهيئة الحسابات. تحققي من إعدادات الاتصال ثم أعيدي المحاولة.\n$message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
}
