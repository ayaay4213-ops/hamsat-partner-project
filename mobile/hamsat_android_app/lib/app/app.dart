import 'package:flutter/material.dart';
import '../core/theme/hamsat_theme.dart';
import '../features/web_shell/presentation/hamsat_web_app.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'همسات',
      debugShowCheckedModeBanner: false,
      theme: HamsatTheme.dark,
      home: const HamsatWebApp(),
    );
  }
}
