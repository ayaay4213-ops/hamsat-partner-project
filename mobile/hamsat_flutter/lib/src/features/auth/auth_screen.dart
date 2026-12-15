import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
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

  bool _busy = false;
  bool _isSignUp = false;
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
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      if (_isSignUp) {
        final response = await _repository.signUp(_email.text, _password.text);
        if (!mounted) return;
        setState(() {
          _isError = false;
          _message = response.session == null
              ? 'تم إنشاء الحساب. تحققي من بريدك لتأكيد الحساب لأول مرة.'
              : 'تم إنشاء حسابك بنجاح. أهلًا بك في HAMSAT.';
        });
      } else {
        await _repository.signIn(_email.text, _password.text);
      }
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = _friendlyError(error.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = 'تعذر الاتصال بخدمة الدخول. حاولي مجددًا.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() {
        _isError = true;
        _message = 'اكتبي بريدك الإلكتروني أولًا لإرسال رابط تعيين كلمة مرور جديدة.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _repository.sendPasswordReset(email);
      if (!mounted) return;
      setState(() {
        _isError = false;
        _message = 'أرسلنا رابط تعيين كلمة مرور جديدة. استخدميه مرة واحدة ثم ادخلي بالبريد وكلمة المرور.';
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = _friendlyError(error.message);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = 'تعذر إرسال رابط الاستعادة. حاولي مجددًا.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String message) {
    final value = message.toLowerCase();
    if (value.contains('invalid login credentials')) {
      return 'البريد أو كلمة المرور غير صحيحة. إذا كان حسابك قديمًا بلا كلمة مرور، استخدمي «نسيت كلمة المرور» لتعيينها مرة واحدة.';
    }
    if (value.contains('user already registered')) {
      return 'هذا البريد مسجل مسبقًا. انتقلي إلى تسجيل الدخول أو استخدمي «نسيت كلمة المرور» لتعيين كلمة مرور لحسابك القديم.';
    }
    if (value.contains('password') && value.contains('weak')) {
      return 'اختاري كلمة مرور أقوى من 8 أحرف.';
    }
    if (value.contains('rate limit')) {
      return 'طلبات كثيرة خلال وقت قصير. انتظري قليلًا ثم حاولي مجددًا.';
    }
    if (value.contains('invalid email')) return 'البريد الإلكتروني غير صحيح.';
    return message;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
        backgroundColor: HamsatApp.background,
        body: ColoredBox(
          color: HamsatApp.background,
          child: SizedBox.expand(
            child: SafeArea(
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
                      const Icon(Icons.graphic_eq_rounded,
                          color: HamsatApp.gold, size: 66),
                      const SizedBox(height: 12),
                      const Text(
                        'HAMSAT',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: HamsatApp.gold,
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'مساحة من الألفة والجمال',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 28),
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(value: false, label: Text(l10n.signIn)),
                          ButtonSegment(value: true, label: Text(l10n.createAccount)),
                        ],
                        selected: {_isSignUp},
                        onSelectionChanged: _busy
                            ? null
                            : (selection) => setState(() {
                                  _isSignUp = selection.first;
                                  _message = null;
                                }),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline),
                          hintText: 'name@example.com',
                        ),
                        validator: (value) =>
                            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                    .hasMatch((value ?? '').trim())
                                ? null
                                : 'أدخلي بريدًا إلكترونيًا صحيحًا.',
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _password,
                        obscureText: _hidePassword,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autofillHints: _isSignUp
                            ? const [AutofillHints.newPassword]
                            : const [AutofillHints.password],
                        decoration: InputDecoration(
                          labelText: l10n.password,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                                () => _hidePassword = !_hidePassword),
                            icon: Icon(_hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) => (value ?? '').length >= 8
                            ? null
                            : 'كلمة المرور يجب أن تكون 8 أحرف على الأقل.',
                      ),
                      if (!_isSignUp)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _busy ? null : _forgotPassword,
                            child: const Text('نسيت كلمة المرور؟'),
                          ),
                        ),
                      const SizedBox(height: 8),
                      const Text(
                        'ادخلي إلى HAMSAT مباشرة بالبريد وكلمة المرور. لن يظهر بريدك الإلكتروني كاسم عام داخل همسات.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white60, height: 1.6, fontSize: 12),
                      ),
                      if (_message != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _message!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: _isError ? Colors.redAccent : HamsatApp.teal,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: HamsatApp.gold,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: _busy
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(_isSignUp ? 'إنشاء الحساب' : 'دخول إلى HAMSAT'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
              ),
            ),
          ),
        ),
      );
  }
}

class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key});

  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _repository = AuthRepository();
  bool _busy = false;
  String? _message;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_password.text.length < 8 || _password.text != _confirm.text) {
      setState(() => _message = _password.text.length < 8
          ? 'كلمة المرور يجب أن تكون 8 أحرف على الأقل.'
          : 'كلمتا المرور غير متطابقتين.');
      return;
    }
    setState(() { _busy = true; _message = null; });
    try {
      await _repository.updatePassword(_password.text);
      if (!mounted) return;
      setState(() => _message = 'تم حفظ كلمة المرور. يمكنك الآن استخدام البريد وكلمة المرور للدخول.');
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _message = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _message = 'تعذر حفظ كلمة المرور. حاولي مجددًا.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('تعيين كلمة مرور جديدة', textAlign: TextAlign.center,
                  style: TextStyle(color: HamsatApp.gold, fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                TextField(controller: _password, obscureText: true,
                  decoration: const InputDecoration(labelText: 'كلمة المرور الجديدة')),
                const SizedBox(height: 12),
                TextField(controller: _confirm, obscureText: true,
                  decoration: const InputDecoration(labelText: 'تأكيد كلمة المرور')),
                if (_message != null) ...[
                  const SizedBox(height: 12),
                  Text(_message!, textAlign: TextAlign.center),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _save,
                  style: FilledButton.styleFrom(backgroundColor: HamsatApp.gold, foregroundColor: Colors.black),
                  child: _busy ? const CircularProgressIndicator() : const Text('حفظ كلمة المرور'),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
