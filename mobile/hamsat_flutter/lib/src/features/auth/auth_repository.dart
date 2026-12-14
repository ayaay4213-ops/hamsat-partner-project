import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/hamsat_supabase.dart';

class AuthRepository {
  SupabaseClient get _client => HamsatSupabase.client;

  Future<void> signIn({required String email, required String password}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_validEmail(normalizedEmail)) {
      throw const AuthException('أدخلي بريدًا إلكترونيًا صحيحًا.');
    }
    if (password.isEmpty) throw const AuthException('أدخلي كلمة المرور.');
    await _client.auth.signInWithPassword(email: normalizedEmail, password: password);
  }

  Future<bool> signUp({required String email, required String password}) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_validEmail(normalizedEmail)) {
      throw const AuthException('أدخلي بريدًا إلكترونيًا صحيحًا.');
    }
    if (password.length < 6) {
      throw const AuthException('كلمة المرور يجب ألا تقل عن 6 أحرف.');
    }
    final response = await _client.auth.signUp(email: normalizedEmail, password: password);
    return response.session == null;
  }

  Future<void> sendPasswordReset(String email) async {
    final normalizedEmail = email.trim().toLowerCase();
    if (!_validEmail(normalizedEmail)) {
      throw const AuthException('أدخلي بريدًا إلكترونيًا صحيحًا.');
    }
    await _client.auth.resetPasswordForEmail(normalizedEmail);
  }

  Future<void> signOut() => _client.auth.signOut();

  bool _validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
}
