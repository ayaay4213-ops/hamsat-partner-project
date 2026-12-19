import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatLevelsScreen extends StatefulWidget {
  const HamsatLevelsScreen({super.key});

  @override
  State<HamsatLevelsScreen> createState() => _HamsatLevelsScreenState();
}

class _HamsatLevelsScreenState extends State<HamsatLevelsScreen> {
  late Future<_LevelData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_LevelData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final results = await Future.wait([
      client.from('profiles').select('charisma_level,wealth_level,vip_level')
          .eq('id', user.id).single(),
      client.from('user_progress').select('xp,level')
          .eq('user_id', user.id).maybeSingle(),
    ]);
    final profile = results[0] as Map<String, dynamic>;
    final progress = results[1] as Map<String, dynamic>?;
    return _LevelData(
      overall: (progress?['level'] as num?)?.toInt() ?? 1,
      xp: (progress?['xp'] as num?)?.toInt() ?? 0,
      charisma: (profile['charisma_level'] as num?)?.toInt() ?? 1,
      wealth: (profile['wealth_level'] as num?)?.toInt() ?? 1,
      vip: (profile['vip_level'] as num?)?.toInt() ?? 0,
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        title: const Text('المستويات'),
        backgroundColor: HamsatColors.background,
        foregroundColor: const Color(0xFFF4E7CC),
      ),
      body: RefreshIndicator(
        color: HamsatColors.gold,
        onRefresh: _refresh,
        child: FutureBuilder<_LevelData>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
            }
            if (snapshot.hasError) {
              return ListView(children: [
                const SizedBox(height: 100),
                Center(child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('تعذّر تحميل المستويات\n${snapshot.error}',
                    textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                )),
              ]);
            }
            final data = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF49351C), Color(0xFF21190F), Color(0xFF17120C)],
                    ),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .35)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('HAMSAT LEVEL CENTER',
                      style: TextStyle(color: HamsatColors.gold, fontSize: 10, letterSpacing: 2)),
                    const SizedBox(height: 8),
                    const Text('مستوياتك وإنجازاتك',
                      style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 21, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    Row(children: [
                      const Icon(Icons.stars_rounded, color: HamsatColors.gold, size: 30),
                      const SizedBox(width: 10),
                      Text('المستوى العام ${data.overall}',
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 6),
                    Text('${data.xp} XP مسجلة في حسابك',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  ]),
                ),
                const SizedBox(height: 16),
                _LevelTile(icon: Icons.mic_rounded, title: 'الكاريزما',
                  value: data.charisma.toString(), detail: 'مستوى الكاريزما المسجل في ملفك'),
                _LevelTile(icon: Icons.diamond_outlined, title: 'الثروة',
                  value: data.wealth.toString(), detail: 'مستوى الثروة المعتمد من الخادم'),
                _LevelTile(icon: Icons.workspace_premium_outlined, title: 'VIP',
                  value: data.vip > 0 ? 'VIP ${data.vip}' : 'غير مشترك',
                  detail: 'حالة عضوية VIP الحالية'),
                const SizedBox(height: 12),
                const Text('تُعرض المستويات من سجلات حسابك الفعلية؛ لا يتم احتساب نقاط أو مكافآت تقديرية داخل التطبيق.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white54, fontSize: 12, height: 1.6)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LevelData {
  const _LevelData({required this.overall, required this.xp, required this.charisma,
    required this.wealth, required this.vip});
  final int overall, xp, charisma, wealth, vip;
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({required this.icon, required this.title, required this.value, required this.detail});
  final IconData icon;
  final String title, value, detail;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: Row(children: [
      Icon(icon, color: HamsatColors.gold, size: 28),
      const SizedBox(width: 13),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(detail, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ])),
      Text(value, style: const TextStyle(color: HamsatColors.gold, fontSize: 19, fontWeight: FontWeight.w800)),
    ]),
  );
}
