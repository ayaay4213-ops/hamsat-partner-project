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
              ? AppLocalizations.of(context)!.signupNeedsConfirmation
              : AppLocalizations.of(context)!.signupSuccess;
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
        _message = AppLocalizations.of(context)!.authUnavailable;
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
        _message = AppLocalizations.of(context)!.resetEmailRequired;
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
        _message = AppLocalizations.of(context)!.resetSent;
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
        _message = AppLocalizations.of(context)!.resetUnavailable;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _friendlyError(String message) {
    final value = message.toLowerCase();
    if (value.contains('invalid login credentials')) {
      return AppLocalizations.of(context)!.invalidCredentials;
    }
    if (value.contains('user already registered')) {
      return AppLocalizations.of(context)!.emailAlreadyRegistered;
    }
    if (value.contains('password') && value.contains('weak')) {
      return AppLocalizations.of(context)!.weakPassword;
    }
    if (value.contains('rate limit')) {
      return AppLocalizations.of(context)!.rateLimit;
    }
    if (value.contains('invalid email'))
      return AppLocalizations.of(context)!.emailInvalid;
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 18),
                        const Icon(
                          Icons.graphic_eq_rounded,
                          color: HamsatApp.gold,
                          size: 66,
                        ),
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
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 28),
                        SegmentedButton<bool>(
                          segments: [
                            ButtonSegment(
                              value: false,
                              label: Text(l10n.signIn),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text(l10n.createAccount),
                            ),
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
                          decoration: InputDecoration(
                            labelText: l10n.email,
                            prefixIcon: Icon(Icons.mail_outline),
                            hintText: l10n.emailHint,
                          ),
                          validator: (value) =>
                              RegExp(
                                r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                              ).hasMatch((value ?? '').trim())
                              ? null
                              : l10n.emailInvalid,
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
                                () => _hidePassword = !_hidePassword,
                              ),
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) => (value ?? '').length >= 8
                              ? null
                              : l10n.passwordMinLength,
                        ),
                        if (!_isSignUp)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: _busy ? null : _forgotPassword,
                              child: Text(l10n.forgotPassword),
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.authDescription,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white60,
                            height: 1.6,
                            fontSize: 12,
                          ),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 14),
                          Text(
                            _message!,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _isError
                                  ? Colors.redAccent
                                  : HamsatApp.teal,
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isSignUp
                                      ? l10n.createAccountAction
                                      : l10n.signInToHamsat,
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
      setState(
        () => _message = _password.text.length < 8
            ? AppLocalizations.of(context)!.passwordMinLength
            : AppLocalizations.of(context)!.passwordMismatch,
      );
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await _repository.updatePassword(_password.text);
      if (!mounted) return;
      setState(() => _message = AppLocalizations.of(context)!.passwordSaved);
    } on AuthException catch (error) {
      if (!mounted) return;
      setState(() => _message = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _message = AppLocalizations.of(context)!.passwordSaveFailed,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.recoveryTitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: HamsatApp.gold,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(labelText: l10n.newPassword),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.confirmPassword,
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(_message!, textAlign: TextAlign.center),
                  ],
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: HamsatApp.gold,
                      foregroundColor: Colors.black,
                    ),
                    child: _busy
                        ? const CircularProgressIndicator()
                        : Text(l10n.savePasswordAction),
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
