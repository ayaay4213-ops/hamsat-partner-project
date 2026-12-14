import 'package:flutter/material.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  static const _gold = Color(0xFFD4AF37);
  static const _background = Color(0xFF120E0A);
  static const _surface = Color(0xFF1B1711);
  static const _teal = Color(0xFF2D8C82);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HAMSAT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _background,
        colorScheme: const ColorScheme.dark(
          primary: _gold,
          secondary: _teal,
          surface: _surface,
        ),
        useMaterial3: true,
      ),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
      home: const _MigrationHome(),
    );
  }
}

class _MigrationHome extends StatelessWidget {
  const _MigrationHome();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.graphic_eq_rounded, size: 64, color: HamsatApp._gold),
                const SizedBox(height: 16),
                const Text(
                  'HAMSAT',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: HamsatApp._gold,
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'نحو تطبيق همسات الأصلي على Flutter',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  'هذه بداية الهيكل التقني. سننقل وظائف التطبيق تدريجيًا مع الحفاظ على خدمات الحسابات والصوت الحالية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.72), height: 1.7),
                ),
                const SizedBox(height: 24),
                const Chip(
                  avatar: Icon(Icons.cloud_done_outlined, color: HamsatApp._teal),
                  label: Text('Flutter migration workspace'),
                  side: BorderSide(color: HamsatApp._teal),
                  backgroundColor: HamsatApp._surface,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
