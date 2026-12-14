import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/hamsat_supabase.dart';

class AuthRepository {
  static const redirectUrl = 'hamsat://auth-callback/';
  SupabaseClient get _client => HamsatSupabase.client;

  Future<void> sendMagicLink(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_validEmail(normalizedEmail)) {
      throw const AuthException('أدخلي بريدًا إلكترونيًا صحيحًا.');
    }
    await _client.auth.signInWithOtp(
      email: normalizedEmail,
      emailRedirectTo: redirectUrl,
      shouldCreateUser: true,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  bool _validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
}
