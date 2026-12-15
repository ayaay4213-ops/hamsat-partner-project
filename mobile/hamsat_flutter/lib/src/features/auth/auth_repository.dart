import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/hamsat_supabase.dart';

class AuthRepository {
  SupabaseClient get _client => HamsatSupabase.client;

  Future<AuthResponse> signIn(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);
    _validateEmail(normalizedEmail);
    _validatePassword(password);
    return _client.auth.signInWithPassword(
      email: normalizedEmail,
      password: password,
    );
  }

  Future<AuthResponse> signUp(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);
    _validateEmail(normalizedEmail);
    _validatePassword(password);
    return _client.auth.signUp(
      email: normalizedEmail,
      password: password,
    );
  }

  Future<void> sendPasswordReset(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    _validateEmail(normalizedEmail);
    await _client.auth.resetPasswordForEmail(
      normalizedEmail,
      redirectTo: 'hamsat://auth-callback/',
    );
  }

  Future<void> updatePassword(String password) async {
    _validatePassword(password);
    await _client.auth.updateUser(UserAttributes(password: password));
  }

  Future<void> signOut() => _client.auth.signOut();

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  void _validateEmail(String value) {
    if (!_validEmail(value)) {
      throw const AuthException('أدخلي بريدًا إلكترونيًا صحيحًا.');
    }
  }

  void _validatePassword(String value) {
    if (value.length < 8) {
      throw const AuthException('كلمة المرور يجب أن تكون 8 أحرف على الأقل.');
    }
  }

  bool _validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);
}
