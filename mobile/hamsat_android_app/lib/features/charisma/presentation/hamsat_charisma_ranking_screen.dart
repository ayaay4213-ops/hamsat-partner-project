import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatCharismaRankingScreen extends StatefulWidget {
  const HamsatCharismaRankingScreen({super.key});

  @override
  State<HamsatCharismaRankingScreen> createState() => _HamsatCharismaRankingScreenState();
}

class _HamsatCharismaRankingScreenState extends State<HamsatCharismaRankingScreen> {
  late Future<List<Map<String, dynamic>>> _ranking;

  @override
  void initState() {
    super.initState();
    _ranking = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await HamsatSupabase.client.from('profiles')
      .select('id,public_id,display_name,handle,avatar_url,country,charisma_level,vip_level')
      .order('charisma_level', ascending: false)
      .order('created_at', ascending: true)
      .limit(50);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _ranking = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('ترتيب الكاريزما'),
      backgroundColor: HamsatColors.background,
      foregroundColor: const Color(0xFFF4E7CC),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _ranking,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 90),
              Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذّر تحميل ترتيب الكاريزما\n${snapshot.error}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              )),
            ]);
          }
          final members = snapshot.data ?? [];
          if (members.isEmpty) {
            return const Center(child: Text('لا توجد بيانات ترتيب حالياً.',
              style: TextStyle(color: Colors.white70)));
          }
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(colors: [Color(0xFF49351C), Color(0xFF21190F)]),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .3)),
                ),
                child: const Column(children: [
                  Icon(Icons.military_tech_rounded, color: HamsatColors.gold, size: 38),
                  SizedBox(height: 8),
                  Text('نجوم همسات', style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 20, fontWeight: FontWeight.w800)),
                  SizedBox(height: 4),
                  Text('ترتيب حسب مستوى الكاريزما المسجل في الحساب',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 12),
              ...List.generate(members.length, (index) {
                final member = members[index];
                final avatar = member['avatar_url']?.toString();
                final level = (member['charisma_level'] as num?)?.toInt() ?? 1;
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: HamsatColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: index < 3
                      ? HamsatColors.gold.withValues(alpha: .4)
                      : Colors.white.withValues(alpha: .06)),
                  ),
                  child: Row(children: [
                    SizedBox(width: 30, child: Text('${index + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: index < 3 ? HamsatColors.gold : Colors.white54,
                        fontWeight: FontWeight.w800, fontSize: 16))),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      radius: 23,
                      backgroundColor: const Color(0xFF49351C),
                      backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
                      child: avatar == null || avatar.isEmpty
                        ? const Icon(Icons.person, color: HamsatColors.gold) : null,
                    ),
                    const SizedBox(width: 11),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((member['display_name'] ?? member['handle'] ?? 'عضو').toString(),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                      Text('UID: ${member['public_id'] ?? '—'}',
                        style: const TextStyle(color: Colors.white38, fontSize: 10)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('LV $level', style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800)),
                      if (((member['vip_level'] as num?)?.toInt() ?? 0) > 0)
                        Text('VIP ${member['vip_level']}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    ]),
                  ]),
                );
              }),
            ],
          );
        },
      ),
    ),
  );
}
