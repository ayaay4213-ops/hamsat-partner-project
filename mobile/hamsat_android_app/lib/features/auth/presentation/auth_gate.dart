import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../home/presentation/hamsat_home_screen.dart';
import 'auth_screen.dart';
import 'password_recovery_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<void> _initialization;
  StreamSubscription<AuthState>? _authSubscription;
  bool _passwordRecoveryPending = false;

  @override
  void initState() {
    super.initState();
    _initialization = HamsatSupabase.initialize().then((_) {
      _authSubscription = HamsatSupabase.client.auth.onAuthStateChange.listen(
        (state) {
          if (!mounted) return;
          if (state.event == AuthChangeEvent.passwordRecovery) {
            setState(() => _passwordRecoveryPending = true);
          } else if (state.event == AuthChangeEvent.signedOut) {
            setState(() => _passwordRecoveryPending = false);
          }
        },
      );
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  void _retryInitialization() {
    setState(() {
      _initialization = HamsatSupabase.initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _StartupError(onRetry: _retryInitialization);
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const _StartupLoading();
        }

        return StreamBuilder<AuthState>(
          stream: HamsatSupabase.client.auth.onAuthStateChange,
          builder: (context, authSnapshot) {
            if (authSnapshot.hasError) {
              return _StartupError(onRetry: _retryInitialization);
            }

            // Supabase restores the persisted session during initialization.
            // The current session is also used before the first stream event.
            if (_passwordRecoveryPending ||
                authSnapshot.data?.event == AuthChangeEvent.passwordRecovery) {
              return const PasswordRecoveryScreen();
            }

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
        backgroundColor: HamsatColors.background,
        body: Center(
          child: CircularProgressIndicator(color: HamsatColors.gold),
        ),
      );
}

class _StartupError extends StatelessWidget {
  const _StartupError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HamsatColors.background,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  color: HamsatColors.gold,
                  size: 42,
                ),
                const SizedBox(height: 14),
                const Text(
                  'تعذّر تهيئة خدمة الحسابات. تحققي من الاتصال بالإنترنت ثم حاولي مجدداً.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, height: 1.6),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('إعادة المحاولة'),
                  style: FilledButton.styleFrom(
                    backgroundColor: HamsatColors.gold,
                    foregroundColor: HamsatColors.background,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
