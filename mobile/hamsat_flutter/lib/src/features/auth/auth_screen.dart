import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import 'auth_repository.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _repository = AuthRepository();
  bool _createAccount = false;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _message = null; });
    try {
      if (_createAccount) {
        final needsConfirmation = await _repository.signUp(
          email: _email.text, password: _password.text,
        );
        if (!mounted) return;
        setState(() {
          _isError = false;
          _message = needsConfirmation
              ? 'تم إنشاء الطلب. تحققي من بريدك لإكمال التسجيل.'
              : 'تم إنشاء الحساب بنجاح.';
        });
      } else {
        await _repository.signIn(email: _email.text, password: _password.text);
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() { _isError = true; _message = _friendlyError(error.message); });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = 'تعذر إكمال العملية. تحققي من الاتصال وحاولي مجددًا.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      setState(() { _isError = true; _message = 'أدخلي بريدك الإلكتروني أولًا.'; });
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await _repository.sendPasswordReset(_email.text);
      if (!mounted) return;
      setState(() {
        _isError = false;
        _message = 'إذا كان البريد مسجلًا، فستصلك رسالة استعادة كلمة المرور.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = 'تعذر إرسال رسالة الاستعادة. تحققي من البريد والاتصال.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String message) {
    final value = message.toLowerCase();
    if (value.contains('invalid login credentials')) return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    if (value.contains('user already registered')) return 'هذا البريد مسجل مسبقًا. سجّلي الدخول بدل إنشاء حساب جديد.';
    if (value.contains('email not confirmed')) return 'يجب تأكيد البريد الإلكتروني قبل تسجيل الدخول.';
    return message;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 18),
                      const Icon(Icons.graphic_eq_rounded, color: HamsatApp.gold, size: 66),
                      const SizedBox(height: 12),
                      const Text('HAMSAT',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(color: HamsatApp.gold, fontSize: 34,
                          fontWeight: FontWeight.w900, letterSpacing: 4)),
                      const SizedBox(height: 8),
                      Text(_createAccount ? 'أنشئي حسابك وابدئي همسات' : 'أهلًا بعودتك',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 30),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofillHints: const [AutofillHints.username, AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)),
                        validator: (value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch((value ?? '').trim())
                            ? null : 'أدخلي بريدًا إلكترونيًا صحيحًا.',
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidePassword,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: 'Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off)),
                        ),
                        validator: (value) {
                          if ((value ?? '').isEmpty) return 'أدخلي كلمة المرور.';
                          if (_createAccount && (value ?? '').length < 6) return 'كلمة المرور يجب ألا تقل عن 6 أحرف.';
                          return null;
                        },
                      ),
                      if (!_createAccount)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _busy ? null : _resetPassword,
                            child: const Text('نسيت كلمة المرور؟')),
                        ),
                      if (_message != null) ...[
                        const SizedBox(height: 12),
                        Text(_message!, textAlign: TextAlign.center,
                          style: TextStyle(color: _isError ? Colors.redAccent : HamsatApp.teal, height: 1.5)),
                      ],
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: HamsatApp.gold, foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16)),
                        child: _busy
                            ? const SizedBox(height: 20, width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(_createAccount ? 'إنشاء حساب' : 'تسجيل الدخول'),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: _busy ? null : () => setState(() {
                          _createAccount = !_createAccount; _message = null;
                        }),
                        child: Text(_createAccount ? 'لديك حساب؟ تسجيل الدخول' : 'مستخدم جديد؟ إنشاء حساب')),
                      const SizedBox(height: 20),
                      Text('بيانات البريد تُستخدم لتسجيل الدخول فقط ولا تظهر كاسم عام داخل التطبيق.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
