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
  final _repository = AuthRepository();
  bool _busy = false;
  String? _message;
  bool _isError = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _busy = true; _message = null; });
    try {
      await _repository.sendMagicLink(_email.text);
      if (!mounted) return;
      setState(() {
        _isError = false;
        _message = 'أرسلنا رابط الدخول إلى بريدك. افتحي الرسالة من هذا الهاتف للمتابعة إلى تطبيق HAMSAT.';
      });
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() { _isError = true; _message = _friendlyError(error.message); });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isError = true;
        _message = 'تعذر إرسال رابط الدخول. تحققي من البريد والاتصال وحاولي مجددًا.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String message) {
    final value = message.toLowerCase();
    if (value.contains('rate limit')) return 'تم طلب روابط كثيرة. انتظري قليلًا ثم حاولي مجددًا.';
    if (value.contains('invalid email')) return 'البريد الإلكتروني غير صحيح.';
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
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                const SizedBox(height: 18),
                const Icon(Icons.graphic_eq_rounded, color: HamsatApp.gold, size: 66),
                const SizedBox(height: 12),
                const Text('HAMSAT', textDirection: TextDirection.ltr, textAlign: TextAlign.center,
                  style: TextStyle(color: HamsatApp.gold, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 4)),
                const SizedBox(height: 8),
                const Text('مساحة من الألفة والجمال', textAlign: TextAlign.center, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
                const SizedBox(height: 30),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.left,
                  autofillHints: const [AutofillHints.email],
                  decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline), hintText: 'name@example.com'),
                  validator: (value) => RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim()) ? null : 'أدخلي بريدًا إلكترونيًا صحيحًا.',
                ),
                const SizedBox(height: 12),
                const Text('الدخول وإنشاء الحساب عبر رابط آمن يُرسل إلى بريدك، دون كلمة مرور. لن يظهر بريدك الإلكتروني كاسم عام داخل همسات.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, height: 1.6, fontSize: 12)),
                if (_message != null) ...[
                  const SizedBox(height: 14),
                  Text(_message!, textAlign: TextAlign.center, style: TextStyle(color: _isError ? Colors.redAccent : HamsatApp.teal, height: 1.5)),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  style: FilledButton.styleFrom(backgroundColor: HamsatApp.gold, foregroundColor: Colors.black, padding: const EdgeInsets.symmetric(vertical: 16)),
                  child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('متابعة بالبريد الإلكتروني'),
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
}
