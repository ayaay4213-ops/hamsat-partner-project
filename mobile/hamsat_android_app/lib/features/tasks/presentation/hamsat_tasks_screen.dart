import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatTasksScreen extends StatefulWidget {
  const HamsatTasksScreen({super.key});

  @override
  State<HamsatTasksScreen> createState() => _HamsatTasksScreenState();
}

class _HamsatTasksScreenState extends State<HamsatTasksScreen> {
  late Future<_TaskProgress> _progress;

  @override
  void initState() {
    super.initState();
    _progress = _load();
  }

  Future<_TaskProgress> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final progress = await client.from('user_progress')
      .select('xp,level,updated_at').eq('user_id', user.id).maybeSingle();
    final earned = await client.from('user_badges')
      .select('badge_id,earned_at').eq('user_id', user.id)
      .order('earned_at', ascending: false);
    final catalog = await client.from('badge_catalog')
      .select('id,name,description,icon,rarity,active').eq('active', true);
    final byId = {for (final item in catalog) item['id'].toString(): item};
    final badges = <Map<String, dynamic>>[];
    for (final item in earned) {
      final badge = byId[item['badge_id'].toString()];
      if (badge != null) badges.add({...badge, 'earned_at': item['earned_at']});
    }
    return _TaskProgress(
      xp: (progress?['xp'] as num?)?.toInt() ?? 0,
      level: (progress?['level'] as num?)?.toInt() ?? 1,
      badges: badges,
      updatedAt: progress?['updated_at']?.toString(),
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _progress = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('المهام والإنجازات'),
      backgroundColor: HamsatColors.background,
      foregroundColor: const Color(0xFFF4E7CC),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_TaskProgress>(
        future: _progress,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 90),
              Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذّر تحميل إنجازاتك\n${snapshot.error}',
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
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(colors: [Color(0xFF49351C), Color(0xFF21190F)]),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .3)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('HAMSAT PROGRESS', style: TextStyle(color: HamsatColors.gold, letterSpacing: 2, fontSize: 10)),
                  const SizedBox(height: 8),
                  Text('المستوى ${data.level}',
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 23, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text('${data.xp} نقطة خبرة مسجلة',
                    style: const TextStyle(color: Colors.white70)),
                  if (data.updatedAt != null)
                    Text('آخر تحديث: ${data.updatedAt}',
                      style: const TextStyle(color: Colors.white38, fontSize: 10)),
                ]),
              ),
              const SizedBox(height: 18),
              const Text('إنجازاتك', style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (data.badges.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: HamsatColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: const Text('لم تُسجل شارات مكتسبة بعد. ستظهر هنا تلقائياً عند تحقيق شروطها.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                )
              else
                ...data.badges.map((badge) => Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: HamsatColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
                  ),
                  child: Row(children: [
                    Text((badge['icon'] ?? '✦').toString(), style: const TextStyle(fontSize: 28)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((badge['name'] ?? 'إنجاز').toString(),
                        style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                      Text((badge['description'] ?? '').toString(),
                        style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    ])),
                    Text((badge['rarity'] ?? '').toString(),
                      style: const TextStyle(color: HamsatColors.gold, fontSize: 10)),
                  ]),
                )),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF21190F),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Text(
                  'المهام اليومية ومهام المضيف لا تملك حالياً سجلاً موحداً موثقاً في قاعدة البيانات الأصلية. لذلك نعرض نقاط الخبرة والشارات المؤكدة فقط، ولا نعرض تقدم مهام أو مكافآت غير موجودة.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.6),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _TaskProgress {
  const _TaskProgress({required this.xp, required this.level, required this.badges, this.updatedAt});
  final int xp, level;
  final List<Map<String, dynamic>> badges;
  final String? updatedAt;
}
