import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _creatingAccount = false;
  bool _showPassword = false;
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      final email = _email.text.trim().toLowerCase();
      if (_creatingAccount) {
        final result = await HamsatSupabase.client.auth.signUp(
          email: email,
          password: _password.text,
          emailRedirectTo:
              'https://hamsat-preview-git-hamsat-official-hamsat.vercel.app/',
        );
        if (!mounted) return;
        if (result.session == null) {
          _showResult(
            'تم إنشاء الطلب. إذا كان تأكيد البريد مفعّلاً، افتحي رسالة التأكيد لإكمال التسجيل.',
          );
        }
      } else {
        await HamsatSupabase.client.auth.signInWithPassword(
          email: email,
          password: _password.text,
        );
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(error.message, error: true);
    } catch (_) {
      if (mounted) {
        _showResult('تعذّر الاتصال. تحققي من الإنترنت وحاولي مجدداً.', error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showResult('اكتبي بريدك الإلكتروني أولاً لإرسال رابط استعادة كلمة المرور.', error: true);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await HamsatSupabase.client.auth.resetPasswordForEmail(
        email,
        redirectTo:
            'https://hamsat-preview-git-hamsat-official-hamsat.vercel.app/',
      );
      if (mounted) _showResult('إذا كان البريد مسجلاً، سيصلك رابط استعادة كلمة المرور.');
    } on AuthException catch (error) {
      if (mounted) _showResult(error.message, error: true);
    } catch (_) {
      if (mounted) _showResult('تعذّر إرسال رابط الاستعادة. حاولي لاحقاً.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showResult(String message, {bool error = false}) {
    setState(() {
      _message = message;
      _isError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final gold = HamsatColors.gold;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 28),
                    Icon(Icons.spatial_audio_off_rounded, color: gold, size: 54),
                    const SizedBox(height: 14),
                    Text(
                      'همسات',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: gold,
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'مساحتك للصوت واللقاء',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFB9AA92), fontSize: 15),
                    ),
                    const SizedBox(height: 38),
                    Text(
                      _creatingAccount ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      textDirection: TextDirection.ltr,
                      decoration: _decoration('البريد الإلكتروني', Icons.mail_outline),
                      validator: (value) {
                        final text = (value ?? '').trim();
                        return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
                            ? null
                            : 'أدخلي بريداً إلكترونياً صحيحاً';
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      obscureText: !_showPassword,
                      decoration: _decoration(
                        'كلمة المرور',
                        Icons.lock_outline,
                      ).copyWith(
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                        ),
                      ),
                      validator: (value) {
                        if ((value ?? '').length < 6) return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                        return null;
                      },
                    ),
                    if (_creatingAccount) ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmPassword,
                        obscureText: true,
                        decoration: _decoration('تأكيد كلمة المرور', Icons.lock_outline),
                        validator: (value) => value != _password.text
                            ? 'كلمتا المرور غير متطابقتين'
                            : null,
                      ),
                    ],
                    if (!_creatingAccount)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _busy ? null : _resetPassword,
                          child: const Text('نسيت كلمة المرور؟'),
                        ),
                      ),
                    if (_message != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _isError
                              ? const Color(0xFF451F1B)
                              : const Color(0xFF26351F),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_message!, textAlign: TextAlign.right),
                      ),
                    ],
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 54,
                      child: FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: const Color(0xFF120E0A),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(
                                _creatingAccount ? 'إنشاء الحساب' : 'تسجيل الدخول',
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                                _creatingAccount = !_creatingAccount;
                                _message = null;
                                _formKey.currentState?.reset();
                              }),
                      child: Text(
                        _creatingAccount ? 'لديك حساب؟ تسجيل الدخول' : 'ليس لديك حساب؟ إنشاء حساب',
                        style: TextStyle(color: gold),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: HamsatColors.gold),
        filled: true,
        fillColor: const Color(0xFF211A13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF59462C)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF59462C)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HamsatColors.gold, width: 1.5),
        ),
      );
}
