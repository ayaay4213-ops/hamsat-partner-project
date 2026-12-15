import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/auth/welcome_intro_screen.dart';
import 'services/hamsat_supabase.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  static final ValueNotifier<Locale> localeNotifier = ValueNotifier(const Locale('ar'));

  static Future<void> loadSavedLocale() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('hamsat_locale') ?? 'ar';
      localeNotifier.value = Locale(saved == 'en' ? 'en' : 'ar');
    } catch (_) {}
  }

  static Future<void> setLocale(Locale locale) async {
    final supported = locale.languageCode == 'en' ? const Locale('en') : const Locale('ar');
    localeNotifier.value = supported;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('hamsat_locale', supported.languageCode);
  }

  static const gold = Color(0xFFD4AF37);
  static const background = Color(0xFF120E0A);
  static const surface = Color(0xFF1B1711);
  static const teal = Color(0xFF2D8C82);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
        valueListenable: localeNotifier,
        builder: (context, locale, _) => MaterialApp(
        title: 'HAMSAT',
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: background,
          colorScheme: const ColorScheme.dark(
            primary: gold,
            secondary: teal,
            surface: surface,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: .10)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: gold),
            ),
          ),
          useMaterial3: true,
        ),
        builder: (context, child) => ColoredBox(
          color: background,
          child: Directionality(
            textDirection: locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
            child: child ?? const SizedBox.expand(),
          ),
        ),
        home: const _AuthGate(),
      ));
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _loadingIntro = true;
  bool _introSeen = false;

  @override
  void initState() {
    super.initState();
    _loadIntroPreference();
  }

  Future<void> _loadIntroPreference() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      _introSeen = preferences.getBool('hamsat_intro_seen_v2') ?? false;
    } catch (_) {
      _introSeen = true;
    }
    if (mounted) setState(() => _loadingIntro = false);
  }

  Future<void> _continueFromIntro() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('hamsat_intro_seen_v2', true);
    } catch (_) {}
    if (mounted) setState(() => _introSeen = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingIntro) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: HamsatApp.gold)),
      );
    }
    if (!_introSeen && HamsatSupabase.currentSession == null) {
      return WelcomeIntroScreen(onContinue: _continueFromIntro);
    }
    return StreamBuilder<AuthState>(
      stream: HamsatSupabase.authChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            HamsatSupabase.currentSession == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            ),
          );
        }
        if (snapshot.data?.event == AuthChangeEvent.passwordRecovery) {
          return const PasswordRecoveryScreen();
        }
        return HamsatSupabase.currentSession == null
            ? const AuthScreen()
            : const HomeScreen();
      },
    );
  }
}
