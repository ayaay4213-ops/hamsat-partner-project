import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _busy = false;
  bool _showPassword = false;
  bool _passwordUpdated = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _savePassword() async {
    if (_busy) return;

    final password = _password.text;
    if (password.length < 8) {
      setState(
        () => _message = 'كلمة المرور يجب أن تتكون من 8 أحرف على الأقل.',
      );
      return;
    }

    if (password != _confirmPassword.text) {
      setState(() => _message = 'كلمتا المرور غير متطابقتين.');
      return;
    }

    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await HamsatSupabase.client.auth.updateUser(
        UserAttributes(password: password),
      );
      if (mounted) {
        setState(() {
          _passwordUpdated = true;
          _message =
              'تم تحديث كلمة المرور بنجاح. اضغطي للعودة وتسجيل الدخول بكلمتك الجديدة.';
        });
      }
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _message = 'تعذّر تحديث كلمة المرور: ${error.message}');
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _message = 'حدث خطأ أثناء تحديث كلمة المرور. حاولي مجدداً.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _returnToSignIn() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await HamsatSupabase.client.auth.signOut();
    } on AuthException catch (error) {
      if (mounted) {
        setState(() => _message = 'تعذّر تسجيل الخروج: ${error.message}');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: HamsatColors.background,
        appBar: AppBar(
          backgroundColor: HamsatColors.background,
          title: const Text('تعيين كلمة مرور جديدة'),
        ),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.lock_reset_rounded,
                    color: HamsatColors.gold,
                    size: 54,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'أنشئي كلمة مرور جديدة لحساب همسات.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 17),
                  ),
                  const SizedBox(height: 24),
                  if (!_passwordUpdated)
                    TextField(
                      controller: _password,
                      obscureText: !_showPassword,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور الجديدة',
                        suffixIcon: IconButton(
                          onPressed: () => setState(
                            () => _showPassword = !_showPassword,
                          ),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off
                                : Icons.visibility,
                          ),
                        ),
                      ),
                    ),
                  if (!_passwordUpdated) const SizedBox(height: 14),
                  if (!_passwordUpdated)
                    TextField(
                      controller: _confirmPassword,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'تأكيد كلمة المرور',
                      ),
                    ),
                  if (_message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: HamsatColors.gold),
                    ),
                  ],
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : _passwordUpdated
                            ? _returnToSignIn
                            : _savePassword,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _passwordUpdated
                                ? 'العودة إلى تسجيل الدخول'
                                : 'حفظ كلمة المرور',
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
