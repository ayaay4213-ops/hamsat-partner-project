import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

import 'theme/hamsat_design_tokens.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/auth/welcome_intro_screen.dart';
import 'services/hamsat_supabase.dart';
import 'services/room_mini_controller.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  static final ValueNotifier<Locale> localeNotifier = ValueNotifier(
    const Locale('ar'),
  );

  static Future<void> loadSavedLocale() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getString('hamsat_locale') ?? 'ar';
      localeNotifier.value = Locale(saved == 'en' ? 'en' : 'ar');
    } catch (_) {}
  }

  static Future<void> setLocale(Locale locale) async {
    final supported = locale.languageCode == 'en'
        ? const Locale('en')
        : const Locale('ar');
    localeNotifier.value = supported;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('hamsat_locale', supported.languageCode);
  }

  // These values are taken from the final HAMSAT web reference layer
  // (hamsat-reference-rebuild.css), not from a newly invented palette.
  static const gold = HamsatDesignTokens.gold;
  static const background = HamsatDesignTokens.background;
  static const surface = HamsatDesignTokens.panel2;
  static const teal = HamsatDesignTokens.navyAccent;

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
          textDirection: locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: Stack(
            children: [
              Positioned.fill(child: child ?? const SizedBox.expand()),
              const RoomMiniBubbleOverlay(),
            ],
          ),
        ),
      ),
      home: const _AuthGate(),
    ),
  );
}

class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _loadingIntro = true;
  bool _introSeen = false;
  bool _showBrandSplash = true;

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
      // If local preferences are unavailable, fail open and still show the
      // welcome screen rather than silently skipping the first-run intro.
      _introSeen = false;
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
    if (_showBrandSplash) {
      return _BrandSplashScreen(
        onComplete: () {
          if (mounted) setState(() => _showBrandSplash = false);
        },
      );
    }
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

class _BrandSplashScreen extends StatefulWidget {
  const _BrandSplashScreen({required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<_BrandSplashScreen> createState() => _BrandSplashScreenState();
}

class _BrandSplashScreenState extends State<_BrandSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _scale = Tween<double>(
      begin: .94,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.forward();
    Future<void>.delayed(const Duration(milliseconds: 1750), () {
      if (mounted) widget.onComplete();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatApp.background,
    body: Center(
      child: FadeTransition(
        opacity: _fade,
        child: ScaleTransition(
          scale: _scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/branding/hamsat_icon.png',
                width: 104,
                height: 104,
                fit: BoxFit.contain,
              ),
              const SizedBox(height: 18),
              const Text(
                'همسات',
                style: TextStyle(
                  color: HamsatApp.gold,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'H A M S A T',
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
