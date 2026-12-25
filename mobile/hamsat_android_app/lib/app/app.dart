import 'package:flutter/material.dart';

import '../core/config/supabase_config.dart';
import '../core/theme/hamsat_theme.dart';
import '../features/auth/presentation/auth_gate.dart';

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
          : const Scaffold(
              body: Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'إعدادات الاتصال غير مكتملة. يرجى إعادة تثبيت النسخة المعتمدة أو التواصل مع الدعم.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
    );
  }
}
