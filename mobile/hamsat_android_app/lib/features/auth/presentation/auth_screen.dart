import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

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
  late final VideoPlayerController _welcomeVideo;

  @override
  void initState() {
    super.initState();
    _welcomeVideo = VideoPlayerController.asset('assets/auth/hamsat-welcome.mp4');
    _initializeWelcomeVideo();
  }

  Future<void> _initializeWelcomeVideo() async {
    try {
      await _welcomeVideo.initialize();
      await _welcomeVideo.setLooping(true);
      await _welcomeVideo.setVolume(0.65);
      if (!mounted) return;
      setState(() {});
      await _welcomeVideo.play();
    } catch (_) {
      // The login form remains usable if video decoding is unavailable.
    }
  }

  @override
  void dispose() {
    _welcomeVideo.dispose();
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
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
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

  String _friendlyAuthError(AuthException error) {
    final message = error.message.toLowerCase();
    if (message.contains('invalid login credentials')) {
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    }
    if (message.contains('email not confirmed')) {
      return 'يرجى تأكيد بريدك الإلكتروني من الرسالة التي وصلتك قبل تسجيل الدخول.';
    }
    if (message.contains('user already registered')) {
      return 'هذا البريد مسجّل مسبقاً. جرّبي تسجيل الدخول بدلاً من إنشاء حساب جديد.';
    }
    if (message.contains('password should be at least')) {
      return 'كلمة المرور قصيرة جداً. اختاري كلمة مرور أطول.';
    }
    if (message.contains('rate limit') || message.contains('too many requests')) {
      return 'حاولتِ مرات كثيرة خلال وقت قصير. انتظري قليلاً ثم أعيدي المحاولة.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'تعذّر الاتصال بالإنترنت. تحققي من الشبكة ثم حاولي مجدداً.';
    }
    return 'تعذّرت العملية. تحققي من البيانات وحاولي مجدداً.';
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
      backgroundColor: HamsatColors.background,
      body: Stack(
        children: [
          Positioned(
            top: -120,
            left: -90,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [const Color(0x44F3B73F), Colors.transparent],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 178,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            color: const Color(0xFF251D13),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFF8E713B),
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .38),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                              BoxShadow(
                                color: gold.withValues(alpha: .08),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_welcomeVideo.value.isInitialized)
                                FittedBox(
                                  fit: BoxFit.cover,
                                  child: SizedBox(
                                    width: _welcomeVideo.value.size.width,
                                    height: _welcomeVideo.value.size.height,
                                    child: VideoPlayer(_welcomeVideo),
                                  ),
                                )
                              else
                                const DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Color(0xFF49371E),
                                        Color(0xFF18130C),
                                      ],
                                    ),
                                  ),
                                ),
                              const DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x22000000),
                                      Color(0x99000000),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  width: 58,
                                  height: 58,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xEE18130C),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: gold, width: 1.3),
                                  ),
                                  child: ClipOval(
                                    child: Image.asset(
                                      'assets/auth/hamsat-logo.png',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, __, ___) => Icon(
                                        Icons.graphic_eq_rounded,
                                        color: gold,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 16,
                                right: 16,
                                bottom: 14,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text(
                                      'HAMSAT',
                                      style: TextStyle(
                                        color: Color(0xFFFFD77B),
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 3,
                                        shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    const Text(
                                      'مساحتك للصوت واللقاء',
                                      textDirection: TextDirection.rtl,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        shadows: [Shadow(color: Colors.black, blurRadius: 7)],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (!_welcomeVideo.value.isInitialized)
                                Positioned(
                                  left: 14,
                                  top: 14,
                                  child: Icon(Icons.auto_awesome, color: gold.withValues(alpha: .8)),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        Container(
                          padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topRight,
                              end: Alignment.bottomLeft,
                              colors: [Color(0xF52B2115), Color(0xF51D170F)],
                            ),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0x886E5630),
                              width: 1.1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .32),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                              BoxShadow(
                                color: gold.withValues(alpha: .035),
                                blurRadius: 20,
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                _creatingAccount ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _creatingAccount
                                    ? 'انضمي إلى مجتمع همسات'
                                    : 'سجّلي الدخول لمتابعة لقاءاتك',
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  color: HamsatColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 20),
                              TextFormField(
                                controller: _email,
                                keyboardType: TextInputType.emailAddress,
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(color: Colors.white),
                                decoration: _decoration('البريد الإلكتروني', Icons.mail_outline),
                                validator: (value) {
                                  final text = (value ?? '').trim();
                                  return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
                                      ? null
                                      : 'أدخلي بريداً إلكترونياً صحيحاً';
                                },
                              ),
                              const SizedBox(height: 13),
                              TextFormField(
                                controller: _password,
                                obscureText: !_showPassword,
                                style: const TextStyle(color: Colors.white),
                                decoration: _decoration('كلمة المرور', Icons.lock_outline).copyWith(
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(() => _showPassword = !_showPassword),
                                    icon: Icon(
                                      _showPassword ? Icons.visibility_off : Icons.visibility,
                                      color: HamsatColors.muted,
                                    ),
                                  ),
                                ),
                                validator: (value) {
                                  if ((value ?? '').length < 6) {
                                    return 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
                                  }
                                  return null;
                                },
                              ),
                              if (_creatingAccount) ...[
                                const SizedBox(height: 13),
                                TextFormField(
                                  controller: _confirmPassword,
                                  obscureText: true,
                                  style: const TextStyle(color: Colors.white),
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
                                    border: Border.all(
                                      color: _isError
                                          ? const Color(0xFF9A5145)
                                          : const Color(0xFF607B45),
                                    ),
                                  ),
                                  child: Text(
                                    _message!,
                                    textDirection: TextDirection.rtl,
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 19),
                              SizedBox(
                                height: 54,
                                child: FilledButton(
                                  onPressed: _busy ? null : _submit,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: gold,
                                    foregroundColor: const Color(0xFF171109),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    elevation: 4,
                                    shadowColor: gold.withValues(alpha: .22),
                                  ),
                                  child: _busy
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Color(0xFF171109),
                                          ),
                                        )
                                      : Text(
                                          _creatingAccount ? 'إنشاء الحساب' : 'تسجيل الدخول',
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: _busy
                                    ? null
                                    : () => setState(() {
                                          _creatingAccount = !_creatingAccount;
                                          _message = null;
                                          _formKey.currentState?.reset();
                                        }),
                                child: Text(
                                  _creatingAccount
                                      ? 'لديك حساب؟ تسجيل الدخول'
                                      : 'ليس لديك حساب؟ إنشاء حساب',
                                  style: TextStyle(
                                    color: gold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'همسات • لقاءات تجمعنا',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF806D4D),
                            fontSize: 10,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
