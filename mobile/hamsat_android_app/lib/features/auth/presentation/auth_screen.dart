import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with WidgetsBindingObserver {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  bool _creatingAccount = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _busy = false;
  bool _verificationPending = false;
  String? _message;
  bool _isError = false;

  late final VideoPlayerController _welcomeVideo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _welcomeVideo =
        VideoPlayerController.asset('assets/auth/hamsat-welcome.mp4');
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
      // Keep authentication available when video decoding is unsupported.
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_welcomeVideo.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      _welcomeVideo.play();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _welcomeVideo.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _welcomeVideo.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
      _verificationPending = false;
    });

    try {
      final email = _email.text.trim().toLowerCase();
      if (_creatingAccount) {
        final result = await HamsatSupabase.client.auth.signUp(
          email: email,
          password: _password.text,
          emailRedirectTo: _authRedirectUri,
        );
        if (!mounted) return;
        if (result.session == null) {
          setState(() => _verificationPending = true);
          _showResult(
            'تم إرسال طلب إنشاء الحساب. افتحي رسالة تأكيد البريد إن طُلب منك ذلك، ثم عودي لتسجيل الدخول.',
          );
        } else {
          _showResult('تم إنشاء الحساب بنجاح.');
        }
      } else {
        await HamsatSupabase.client.auth.signInWithPassword(
          email: email,
          password: _password.text,
        );
        // AuthGate observes Supabase auth state and opens the home screen.
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
    } catch (_) {
      if (mounted) {
        _showResult(
          'تعذّر الاتصال بالخدمة. تحققي من الإنترنت ثم حاولي مجدداً.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static const _authRedirectUri = 'com.hamsat.app://login-callback';

  Future<void> _resendConfirmationEmail() async {
    if (_busy) return;
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showResult(
        'اكتبي بريدك الإلكتروني الصحيح أولاً لإعادة إرسال رسالة التأكيد.',
        error: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await HamsatSupabase.client.auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: _authRedirectUri,
      );
      if (mounted) {
        _showResult('أعدنا إرسال رسالة تأكيد البريد. افحصي الوارد والرسائل غير المرغوب فيها.');
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
    } catch (_) {
      if (mounted) _showResult('تعذّر إعادة إرسال رسالة التأكيد. حاولي لاحقاً.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showResult('اكتبي بريدك الإلكتروني الصحيح أولاً لإرسال رابط الاستعادة.', error: true);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await HamsatSupabase.client.auth.resetPasswordForEmail(
        email,
        redirectTo: _authRedirectUri,
      );
      if (mounted) {
        _showResult('إذا كان البريد مسجلاً، فستصلك رسالة لاستعادة كلمة المرور. افتحيها على هذا الهاتف للعودة إلى همسات.');
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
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
      return 'هذا البريد مسجّل مسبقاً. اختاري تسجيل الدخول بدلاً من إنشاء حساب جديد.';
    }
    if (message.contains('password should be at least') ||
        message.contains('password is too short')) {
      return 'كلمة المرور قصيرة جداً. اختاري كلمة مرور أطول.';
    }
    if (message.contains('rate limit') ||
        message.contains('too many requests')) {
      return 'حاولتِ مرات كثيرة خلال وقت قصير. انتظري قليلاً ثم أعيدي المحاولة.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'تعذّر الاتصال بالإنترنت. تحققي من الشبكة ثم حاولي مجدداً.';
    }
    return 'تعذّرت العملية. تحققي من البيانات وحاولي مجدداً.';
  }

  void _showResult(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _isError = error;
    });
  }

  void _switchMode() {
    if (_busy) return;
    setState(() {
      _creatingAccount = !_creatingAccount;
      _verificationPending = false;
      _message = null;
      _formKey.currentState?.reset();
      _password.clear();
      _confirmPassword.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gold = HamsatColors.gold;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: HamsatColors.background,
        body: Stack(
          children: [
            const Positioned(
              top: -150,
              right: -100,
              child: _GlowOrb(size: 300, color: Color(0x334B8BCB)),
            ),
            const Positioned(
              bottom: -170,
              left: -120,
              child: _GlowOrb(size: 320, color: Color(0x22D6A83F)),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildWelcomeBanner(gold),
                            const SizedBox(height: 22),
                            _buildFormCard(gold),
                            const SizedBox(height: 20),
                            Text(
                              'همسات • لقاءات تجمعنا',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: HamsatColors.muted.withValues(alpha: .72),
                                fontSize: 11,
                                letterSpacing: .4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner(Color gold) {
    return Container(
      height: 190,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: HamsatColors.surfaceDeep,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: HamsatColors.borderStrong.withValues(alpha: .7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .34),
            blurRadius: 28,
            offset: const Offset(0, 14),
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
            Image.asset(
              'assets/auth/hamsat-logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: HamsatColors.surfaceDeep,
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x16000A18),
                  Color(0x44000A18),
                  Color(0xD9000A18),
                ],
              ),
            ),
          ),
          Positioned(
            top: 13,
            right: 13,
            child: Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                shape: BoxShape.circle,
                border: Border.all(color: gold, width: 1.4),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/auth/hamsat-logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.graphic_eq_rounded, color: gold, size: 28),
                ),
              ),
            ),
          ),
          Positioned(
            right: 20,
            left: 20,
            bottom: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HAMSAT',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: Color(0xFFFFE5A0),
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.2,
                    shadows: [Shadow(color: Colors.black, blurRadius: 9)],
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'مساحتك للصوت واللقاء',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                  ),
                ),
              ],
            ),
          ),
          if (!_welcomeVideo.value.isInitialized)
            Positioned(
              left: 14,
              top: 14,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: gold.withValues(alpha: .85),
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFormCard(Color gold) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xF20B2C50), Color(0xF2051B35)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: HamsatColors.borderStrong.withValues(alpha: .48),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .28),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _creatingAccount ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _creatingAccount
                ? 'أنشئي حسابك وابدئي رحلتك في همسات'
                : 'سجّلي الدخول لمتابعة لقاءاتك',
            style: const TextStyle(
              color: HamsatColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 21),
          _buildEmailField(),
          const SizedBox(height: 13),
          _buildPasswordField(),
          if (_creatingAccount) ...[
            const SizedBox(height: 13),
            _buildConfirmPasswordField(),
          ],
          if (!_creatingAccount)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null : _resetPassword,
                icon: const Icon(Icons.lock_reset_rounded, size: 18),
                label: const Text('نسيت كلمة المرور؟'),
                style: TextButton.styleFrom(
                  foregroundColor: HamsatColors.paleGold,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                ),
              ),
            ),
          if (_message != null) ...[
            const SizedBox(height: 10),
            _buildMessage(),
          ],
          if (_verificationPending) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _resendConfirmationEmail,
              icon: const Icon(Icons.mark_email_unread_outlined, size: 18),
              label: const Text('إعادة إرسال رسالة التأكيد'),
              style: OutlinedButton.styleFrom(
                foregroundColor: HamsatColors.paleGold,
                side: BorderSide(color: HamsatColors.gold.withValues(alpha: .55)),
              ),
            ),
          ],
          const SizedBox(height: 17),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: const Color(0xFF06152B),
                disabledBackgroundColor: gold.withValues(alpha: .55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 3,
              ),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF06152B),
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
            onPressed: _busy ? null : _switchMode,
            child: Text(
              _creatingAccount
                  ? 'لديك حساب؟ تسجيل الدخول'
                  : 'ليس لديك حساب؟ إنشاء حساب',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email, AutofillHints.username],
      enabled: !_busy,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration(
        'البريد الإلكتروني',
        Icons.alternate_email_rounded,
      ),
      validator: (value) {
        final email = (value ?? '').trim();
        return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
            ? null
            : 'أدخلي بريداً إلكترونياً صحيحاً';
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _password,
      obscureText: !_showPassword,
      textInputAction:
          _creatingAccount ? TextInputAction.next : TextInputAction.done,
      autofillHints: _creatingAccount
          ? const [AutofillHints.newPassword]
          : const [AutofillHints.password],
      enabled: !_busy,
      onFieldSubmitted: (_) {
        if (!_creatingAccount) _submit();
      },
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration('كلمة المرور', Icons.lock_outline_rounded)
          .copyWith(
        suffixIcon: IconButton(
          tooltip: _showPassword ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
          onPressed: () => setState(() => _showPassword = !_showPassword),
          icon: Icon(
            _showPassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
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
    );
  }

  Widget _buildConfirmPasswordField() {
    return TextFormField(
      controller: _confirmPassword,
      obscureText: !_showConfirmPassword,
      textInputAction: TextInputAction.done,
      enabled: !_busy,
      onFieldSubmitted: (_) => _submit(),
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration(
        'تأكيد كلمة المرور',
        Icons.verified_user_outlined,
      ).copyWith(
        suffixIcon: IconButton(
          tooltip: _showConfirmPassword
              ? 'إخفاء كلمة المرور'
              : 'إظهار كلمة المرور',
          onPressed: () => setState(
            () => _showConfirmPassword = !_showConfirmPassword,
          ),
          icon: Icon(
            _showConfirmPassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: HamsatColors.muted,
          ),
        ),
      ),
      validator: (value) => value != _password.text
          ? 'كلمتا المرور غير متطابقتين'
          : null,
    );
  }

  Widget _buildMessage() {
    final color = _isError ? const Color(0xFFFF8F83) : const Color(0xFF9FE0B4);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: .38)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _message!,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: HamsatColors.muted, fontSize: 13),
      prefixIcon: Icon(icon, color: HamsatColors.gold, size: 20),
      filled: true,
      fillColor: const Color(0xFF03172D),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: HamsatColors.border.withValues(alpha: .7),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: HamsatColors.border.withValues(alpha: .58),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: HamsatColors.gold, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE47E72)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE47E72), width: 1.4),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
).hasMatch(email)) {
      _showResult('اكتبي البريد الإلكتروني المستخدم عند إنشاء الحساب.', error: true);
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await HamsatSupabase.client.auth.resend(
        type: OtpType.signup,
        email: email,
      );
      if (mounted) {
        _showResult('أعدنا إرسال رسالة التأكيد. افحصي البريد الوارد والرسائل غير المرغوب فيها.');
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
    } catch (_) {
      if (mounted) _showResult('تعذّر إعادة إرسال رسالة التأكيد. حاولي لاحقاً.', error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy) return;
    final email = _email.text.trim().toLowerCase();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      _showResult(
        'اكتبي بريدك الإلكتروني الصحيح أولاً لإرسال رابط الاستعادة.',
        error: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _message = null;
    });

    try {
      await HamsatSupabase.client.auth.resetPasswordForEmail(\n        email,\n        redirectTo: _authRedirectUri,\n      );
      if (mounted) {
        _showResult(
          'إذا كان البريد مسجلاً، فستصلك رسالة لاستعادة كلمة المرور. افحصي صندوق الوارد والرسائل غير المرغوب فيها.',
        );
      }
    } on AuthException catch (error) {
      if (mounted) _showResult(_friendlyAuthError(error), error: true);
    } catch (_) {
      if (mounted) {
        _showResult('تعذّر إرسال رابط الاستعادة. حاولي لاحقاً.', error: true);
      }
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
      return 'هذا البريد مسجّل مسبقاً. اختاري تسجيل الدخول بدلاً من إنشاء حساب جديد.';
    }
    if (message.contains('password should be at least') ||
        message.contains('password is too short')) {
      return 'كلمة المرور قصيرة جداً. اختاري كلمة مرور أطول.';
    }
    if (message.contains('rate limit') ||
        message.contains('too many requests')) {
      return 'حاولتِ مرات كثيرة خلال وقت قصير. انتظري قليلاً ثم أعيدي المحاولة.';
    }
    if (message.contains('network') || message.contains('socket')) {
      return 'تعذّر الاتصال بالإنترنت. تحققي من الشبكة ثم حاولي مجدداً.';
    }
    return 'تعذّرت العملية. تحققي من البيانات وحاولي مجدداً.';
  }

  void _showResult(String message, {bool error = false}) {
    if (!mounted) return;
    setState(() {
      _message = message;
      _isError = error;
    });
  }

  void _switchMode() {
    if (_busy) return;
    setState(() {
      _creatingAccount = !_creatingAccount;
      _message = null;
      _formKey.currentState?.reset();
      _password.clear();
      _confirmPassword.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final gold = HamsatColors.gold;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: HamsatColors.background,
        body: Stack(
          children: [
            const Positioned(
              top: -150,
              right: -100,
              child: _GlowOrb(size: 300, color: Color(0x334B8BCB)),
            ),
            const Positioned(
              bottom: -170,
              left: -120,
              child: _GlowOrb(size: 320, color: Color(0x22D6A83F)),
            ),
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: AutofillGroup(
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildWelcomeBanner(gold),
                            const SizedBox(height: 22),
                            _buildFormCard(gold),
                            const SizedBox(height: 20),
                            Text(
                              'همسات • لقاءات تجمعنا',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: HamsatColors.muted.withValues(alpha: .72),
                                fontSize: 11,
                                letterSpacing: .4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeBanner(Color gold) {
    return Container(
      height: 190,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: HamsatColors.surfaceDeep,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: HamsatColors.borderStrong.withValues(alpha: .7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .34),
            blurRadius: 28,
            offset: const Offset(0, 14),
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
            Image.asset(
              'assets/auth/hamsat-logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const ColoredBox(
                color: HamsatColors.surfaceDeep,
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x16000A18),
                  Color(0x44000A18),
                  Color(0xD9000A18),
                ],
              ),
            ),
          ),
          Positioned(
            top: 13,
            right: 13,
            child: Container(
              width: 56,
              height: 56,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                shape: BoxShape.circle,
                border: Border.all(color: gold, width: 1.4),
              ),
              child: ClipOval(
                child: Image.asset(
                  'assets/auth/hamsat-logo.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.graphic_eq_rounded, color: gold, size: 28),
                ),
              ),
            ),
          ),
          Positioned(
            right: 20,
            left: 20,
            bottom: 17,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'HAMSAT',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: Color(0xFFFFE5A0),
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3.2,
                    shadows: [Shadow(color: Colors.black, blurRadius: 9)],
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'مساحتك للصوت واللقاء',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                  ),
                ),
              ],
            ),
          ),
          if (!_welcomeVideo.value.isInitialized)
            Positioned(
              left: 14,
              top: 14,
              child: Icon(
                Icons.auto_awesome_rounded,
                color: gold.withValues(alpha: .85),
                size: 20,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildFormCard(Color gold) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 17),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xF20B2C50), Color(0xF2051B35)],
        ),
        borderRadius: BorderRadius.circular(25),
        border: Border.all(
          color: HamsatColors.borderStrong.withValues(alpha: .48),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .28),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _creatingAccount ? 'إنشاء حساب جديد' : 'مرحباً بعودتك',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _creatingAccount
                ? 'أنشئي حسابك وابدئي رحلتك في همسات'
                : 'سجّلي الدخول لمتابعة لقاءاتك',
            style: const TextStyle(
              color: HamsatColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 21),
          _buildEmailField(),
          const SizedBox(height: 13),
          _buildPasswordField(),
          if (_creatingAccount) ...[
            const SizedBox(height: 13),
            _buildConfirmPasswordField(),
          ],
          if (!_creatingAccount)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _busy ? null : _resetPassword,
                icon: const Icon(Icons.lock_reset_rounded, size: 18),
                label: const Text('نسيت كلمة المرور؟'),
                style: TextButton.styleFrom(
                  foregroundColor: HamsatColors.paleGold,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
                ),
              ),
            ),
          if (_message != null) ...[
            const SizedBox(height: 10),
            _buildMessage(),
          ],
          const SizedBox(height: 17),
          SizedBox(
            height: 54,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: const Color(0xFF06152B),
                disabledBackgroundColor: gold.withValues(alpha: .55),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
                elevation: 3,
              ),
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Color(0xFF06152B),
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
            onPressed: _busy ? null : _switchMode,
            child: Text(
              _creatingAccount
                  ? 'لديك حساب؟ تسجيل الدخول'
                  : 'ليس لديك حساب؟ إنشاء حساب',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailField() {
    return TextFormField(
      controller: _email,
      keyboardType: TextInputType.emailAddress,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      textInputAction: TextInputAction.next,
      autofillHints: const [AutofillHints.email, AutofillHints.username],
      enabled: !_busy,
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration(
        'البريد الإلكتروني',
        Icons.alternate_email_rounded,
      ),
      validator: (value) {
        final email = (value ?? '').trim();
        return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
            ? null
            : 'أدخلي بريداً إلكترونياً صحيحاً';
      },
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _password,
      obscureText: !_showPassword,
      textInputAction:
          _creatingAccount ? TextInputAction.next : TextInputAction.done,
      autofillHints: _creatingAccount
          ? const [AutofillHints.newPassword]
          : const [AutofillHints.password],
      enabled: !_busy,
      onFieldSubmitted: (_) {
        if (!_creatingAccount) _submit();
      },
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration('كلمة المرور', Icons.lock_outline_rounded)
          .copyWith(
        suffixIcon: IconButton(
          tooltip: _showPassword ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور',
          onPressed: () => setState(() => _showPassword = !_showPassword),
          icon: Icon(
            _showPassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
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
    );
  }

  Widget _buildConfirmPasswordField() {
    return TextFormField(
      controller: _confirmPassword,
      obscureText: !_showConfirmPassword,
      textInputAction: TextInputAction.done,
      enabled: !_busy,
      onFieldSubmitted: (_) => _submit(),
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: _decoration(
        'تأكيد كلمة المرور',
        Icons.verified_user_outlined,
      ).copyWith(
        suffixIcon: IconButton(
          tooltip: _showConfirmPassword
              ? 'إخفاء كلمة المرور'
              : 'إظهار كلمة المرور',
          onPressed: () => setState(
            () => _showConfirmPassword = !_showConfirmPassword,
          ),
          icon: Icon(
            _showConfirmPassword
                ? Icons.visibility_off_rounded
                : Icons.visibility_rounded,
            color: HamsatColors.muted,
          ),
        ),
      ),
      validator: (value) => value != _password.text
          ? 'كلمتا المرور غير متطابقتين'
          : null,
    );
  }

  Widget _buildMessage() {
    final color = _isError ? const Color(0xFFFF8F83) : const Color(0xFF9FE0B4);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: .38)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            color: color,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _message!,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: HamsatColors.muted, fontSize: 13),
      prefixIcon: Icon(icon, color: HamsatColors.gold, size: 20),
      filled: true,
      fillColor: const Color(0xFF03172D),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: HamsatColors.border.withValues(alpha: .7),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: BorderSide(
          color: HamsatColors.border.withValues(alpha: .58),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: HamsatColors.gold, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE47E72)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xFFE47E72), width: 1.4),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}
