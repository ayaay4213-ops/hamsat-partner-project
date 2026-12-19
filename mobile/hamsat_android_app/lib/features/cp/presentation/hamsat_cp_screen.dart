import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatCpScreen extends StatefulWidget {
  const HamsatCpScreen({super.key});

  @override
  State<HamsatCpScreen> createState() => _HamsatCpScreenState();
}

class _HamsatCpScreenState extends State<HamsatCpScreen> {
  late Future<_CpData> _data;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_CpData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');

    final spaces = await client.from('couple_spaces').select(
      'id,owner_id,partner_id,status,created_at,updated_at',
    ).or('owner_id.eq.${user.id},partner_id.eq.${user.id}')
      .inFilter('status', ['pending', 'active'])
      .order('created_at', ascending: false).limit(1);

    Map<String, dynamic>? space;
    Map<String, dynamic>? partner;
    var incoming = false;
    if (spaces.isNotEmpty) {
      space = Map<String, dynamic>.from(spaces.first);
      final ownerId = space['owner_id'].toString();
      final partnerId = space['partner_id'].toString();
      incoming = partnerId == user.id && ownerId != user.id &&
          space['status'] == 'pending';
      final otherId = ownerId == user.id ? partnerId : ownerId;
      partner = await client.from('profiles').select(
        'id,display_name,handle,avatar_url,public_id',
      ).eq('id', otherId).maybeSingle();
    }

    // Load accepted friends even when the member has no CP space yet;
    // otherwise the empty state cannot offer anyone to invite.
    final requests = await client.from('friend_requests')
      .select('sender_id,receiver_id')
      .eq('status', 'accepted')
      .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}');
    final friendIds = <String>{};
    for (final row in List<Map<String, dynamic>>.from(requests)) {
      final id = row['sender_id'].toString() == user.id
          ? row['receiver_id'].toString()
          : row['sender_id'].toString();
      friendIds.add(id);
    }

    List<Map<String, dynamic>> friends = [];
    if (friendIds.isNotEmpty && space?['status'] != 'active') {
      final rows = await client.from('profiles')
        .select('id,display_name,handle,avatar_url,public_id')
        .inFilter('id', friendIds.toList());
      friends = List<Map<String, dynamic>>.from(rows);
    }
    return _CpData(
      space: space,
      partner: partner,
      incoming: incoming,
      friends: friends,
    );
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _act(Future<void> Function() action, String success) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success)));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذّر تنفيذ العملية: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _invite(Map<String, dynamic> friend) async {
    final user = HamsatSupabase.client.auth.currentUser;
    if (user == null) return;
    await _act(() async {
      await HamsatSupabase.client.from('couple_spaces').insert({
        'owner_id': user.id, 'partner_id': friend['id'], 'status': 'pending',
      });
    }, 'تم إرسال دعوة CP.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(title: const Text('مساحة CP'),
      backgroundColor: HamsatColors.background, foregroundColor: const Color(0xFFF4E7CC)),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_CpData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [Padding(padding: const EdgeInsets.all(24),
              child: Text('تعذّر تحميل مساحة CP\n${snapshot.error}',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)))]);
          }
          final data = snapshot.data!;
          final space = data.space;
          final partner = data.partner;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(colors: [Color(0xFF49351C), Color(0xFF21190F), Color(0xFF17120C)]),
                border: Border.all(color: HamsatColors.gold.withValues(alpha: .3)),
              ),
              child: const Column(children: [
                Text('♡', style: TextStyle(color: HamsatColors.gold, fontSize: 48)),
                SizedBox(height: 8),
                Text('مساحتكما المشتركة', style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 20, fontWeight: FontWeight.w800)),
                SizedBox(height: 6),
                Text('تظهر هنا دعوات CP وحالتها من بيانات همسات.', textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
              ]),
            ),
            const SizedBox(height: 16),
            if (space != null && partner != null) ...[
              _personCard(partner),
              const SizedBox(height: 12),
              if (space['status'] == 'active')
                const Text('مساحة CP مفعّلة بينكما.', textAlign: TextAlign.center,
                  style: TextStyle(color: HamsatColors.gold))
              else ...[
                Text(data.incoming ? 'لديك دعوة CP بانتظار الرد.' : 'دعوة CP بانتظار قبول الطرف الآخر.',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                if (data.incoming) Row(children: [
                  Expanded(child: FilledButton(
                    onPressed: _busy ? null : () => _act(() async {
                      await HamsatSupabase.client.from('couple_spaces')
                        .update({'status': 'active', 'updated_at': DateTime.now().toUtc().toIso8601String()})
                        .eq('id', space['id']);
                    }, 'تم قبول دعوة CP.'),
                    style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold),
                    child: const Text('قبول', style: TextStyle(color: Colors.black)),
                  )),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton(
                    onPressed: _busy ? null : () => _act(() async {
                      await HamsatSupabase.client.from('couple_spaces')
                        .update({'status': 'rejected', 'updated_at': DateTime.now().toUtc().toIso8601String()})
                        .eq('id', space['id']);
                    }, 'تم رفض الدعوة.'),
                    child: const Text('رفض'),
                  )),
                ]),
              ],
              if (space['status'] == 'active' && space['owner_id'].toString() == HamsatSupabase.client.auth.currentUser?.id)
                OutlinedButton(
                  onPressed: _busy ? null : () => _act(() async {
                    await HamsatSupabase.client.from('couple_spaces')
                      .update({'status': 'ended', 'updated_at': DateTime.now().toUtc().toIso8601String()})
                      .eq('id', space['id']);
                  }, 'تم إنهاء مساحة CP.'),
                  child: const Text('إنهاء مساحة CP'),
                ),
            ] else ...[
              const Text('ليس لديك مساحة CP حالياً. اختاري صديقاً لإرسال دعوة.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
              const SizedBox(height: 12),
              if (data.friends.isEmpty)
                const Text('أضيفي أصدقاء أولاً لتتمكني من إرسال دعوة CP.',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white38))
              else
                ...data.friends.map((friend) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF49351C),
                    backgroundImage: (friend['avatar_url']?.toString().isNotEmpty ?? false)
                      ? NetworkImage(friend['avatar_url'].toString()) : null,
                    child: friend['avatar_url'] == null ? const Icon(Icons.person, color: HamsatColors.gold) : null,
                  ),
                  title: Text((friend['display_name'] ?? friend['handle'] ?? 'عضو').toString(),
                    style: const TextStyle(color: Color(0xFFF4E7CC))),
                  subtitle: Text('UID: ${friend['public_id'] ?? '—'}',
                    style: const TextStyle(color: Colors.white38, fontSize: 11)),
                  trailing: TextButton(onPressed: _busy ? null : () => _invite(friend), child: const Text('دعوة')),
                )),
            ],
          ]);
        },
      ),
    ),
  );

  Widget _personCard(Map<String, dynamic> person) => ListTile(
    tileColor: HamsatColors.surface,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    leading: CircleAvatar(
      backgroundColor: const Color(0xFF49351C),
      backgroundImage: (person['avatar_url']?.toString().isNotEmpty ?? false)
        ? NetworkImage(person['avatar_url'].toString()) : null,
      child: person['avatar_url'] == null ? const Icon(Icons.person, color: HamsatColors.gold) : null,
    ),
    title: Text((person['display_name'] ?? person['handle'] ?? 'عضو').toString(),
      style: const TextStyle(color: Color(0xFFF4E7CC))),
    subtitle: Text('UID: ${person['public_id'] ?? '—'}',
      style: const TextStyle(color: Colors.white38, fontSize: 11)),
  );
}

class _CpData {
  const _CpData({required this.space, required this.partner, required this.incoming, required this.friends});
  final Map<String, dynamic>? space, partner;
  final bool incoming;
  final List<Map<String, dynamic>> friends;
}
