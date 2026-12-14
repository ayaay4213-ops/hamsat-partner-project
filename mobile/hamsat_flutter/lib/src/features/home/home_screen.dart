import 'package:flutter/material.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = HamsatSupabase.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('HAMSAT', textDirection: TextDirection.ltr),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () => HamsatSupabase.client.auth.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.verified_user_outlined, color: HamsatApp.gold, size: 52),
              const SizedBox(height: 16),
              const Text('تم تسجيل الدخول بنجاح', style: TextStyle(fontSize: 20)),
              const SizedBox(height: 8),
              Text(
                'هذه شاشة انتقال مؤقتة بعد المصادقة. ستُستبدل بالصفحة الرئيسية الأصلية عند نقل وحدة Home.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withValues(alpha: .65), height: 1.6),
              ),
              const SizedBox(height: 12),
              Text('معرّف الحساب: ${user?.id.substring(0, 8) ?? '—'}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(color: HamsatApp.teal, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}
