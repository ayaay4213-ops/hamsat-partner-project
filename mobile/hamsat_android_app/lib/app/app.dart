import 'package:flutter/material.dart';

import '../core/config/supabase_config.dart';
import '../core/network/supabase_service.dart';
import '../core/theme/hamsat_theme.dart';
import '../features/auth/presentation/auth_gate.dart';
import '../features/web_shell/presentation/hamsat_web_app.dart';

class HamsatApp extends StatelessWidget {
  const HamsatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'همسات',
      debugShowCheckedModeBanner: false,
      theme: HamsatTheme.dark,
      home: HamsatSupabaseConfig.isConfigured
          ? const AuthGate()
          : const HamsatWebApp(),
    );
  }
}
