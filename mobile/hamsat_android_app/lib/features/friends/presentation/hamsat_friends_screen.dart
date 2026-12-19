import 'package:flutter/material.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatFriendsScreen extends StatefulWidget {
  const HamsatFriendsScreen({super.key});

  @override
  State<HamsatFriendsScreen> createState() => _HamsatFriendsScreenState();
}

class _HamsatFriendsScreenState extends State<HamsatFriendsScreen> {
  late Future<_FriendsData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_FriendsData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final requests = await client.from('friend_requests')
        .select('id,sender_id,receiver_id,created_at')
        .eq('status', 'pending')
        .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
        .order('created_at', ascending: false);
    final accepted = await client.from('friend_requests')
        .select('sender_id,receiver_id,created_at')
        .eq('status', 'accepted')
        .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
        .order('created_at', ascending: false);
    final rows = [...List<Map<String, dynamic>>.from(requests),
      ...List<Map<String, dynamic>>.from(accepted)];
    final ids = <String>{};
    for (final row in rows) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      ids.add(sender == user.id ? receiver : sender);
    }
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      List<Map<String, dynamic>>.from(await client.from('profiles')
        .select('id,public_id,handle,display_name,avatar_url,country')
        .inFilter('id', ids.toList()));
    final byId = {for (final p in profiles) p['id'].toString(): p};
    final incoming = <_FriendEntry>[];
    final outgoing = <_FriendEntry>[];
    final friends = <_FriendEntry>[];
    for (final row in requests) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      final other = sender == user.id ? receiver : sender;
      final p = byId[other];
      if (p == null) continue;
      final entry = _FriendEntry(row['id'].toString(), p);
      if (receiver == user.id) { incoming.add(entry); } else { outgoing.add(entry); }
    }
    for (final row in accepted) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      final p = byId[sender == user.id ? receiver : sender];
      if (p != null) friends.add(_FriendEntry('', p));
    }
    return _FriendsData(friends, incoming, outgoing);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _respond(_FriendEntry entry, bool accept) async {
    try {
      await HamsatSupabase.client.from('friend_requests')
          .update({'status': accept ? 'accepted' : 'rejected',
            'responded_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', entry.requestId);
      await _refresh();
      if (mounted) _notice(accept ? 'تم قبول طلب الصداقة.' : 'تم رفض الطلب.');
    } catch (error) {
      if (mounted) _notice('تعذر تنفيذ الطلب: $error');
    }
  }


  Future<void> _findFriend() async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('إضافة صديق', style: TextStyle(color: HamsatColors.gold)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'اسم العضو أو HAMSAT ID'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () async {
              final query = controller.text.trim();
              if (query.length < 2) return;
              try {
                final client = HamsatSupabase.client;
                final currentId = client.auth.currentUser!.id;
                final digits = query.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '').replaceFirst('#', '');
                final numeric = RegExp(r'^\d+
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('الأصدقاء'),
      actions: [IconButton(tooltip: 'إضافة صديق', onPressed: _findFriend, icon: const Icon(Icons.person_add_alt_1_rounded)), IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_FriendsData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل الأصدقاء\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _heading('طلبات واردة', data.incoming.length),
              if (data.incoming.isEmpty) _empty('لا توجد طلبات جديدة'),
              ...data.incoming.map((e) => _person(e, actions: [
                IconButton(tooltip: 'قبول', onPressed: () => _respond(e, true),
                  icon: const Icon(Icons.check_circle, color: HamsatColors.gold)),
                IconButton(tooltip: 'رفض', onPressed: () => _respond(e, false),
                  icon: const Icon(Icons.close_rounded, color: Colors.white54)),
              ])),
              const SizedBox(height: 18),
              _heading('طلبات مرسلة', data.outgoing.length),
              if (data.outgoing.isEmpty) _empty('لا توجد طلبات معلّقة'),
              ...data.outgoing.map((e) => _person(e)),
              const SizedBox(height: 18),
              _heading('قائمة الأصدقاء', data.friends.length),
              if (data.friends.isEmpty) _empty('لم تتم إضافة أصدقاء بعد'),
              ...data.friends.map((e) => _person(e)),
            ],
          );
        },
      ),
    ),
  );

  Widget _heading(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Expanded(child: Text(title, textDirection: TextDirection.rtl,
        style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 16, fontWeight: FontWeight.w800))),
      Text('$count', style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.bold)),
    ]),
  );

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(text, textDirection: TextDirection.rtl,
      style: const TextStyle(color: Colors.white54, fontSize: 12)),
  );

  Widget _person(_FriendEntry entry, {List<Widget> actions = const []}) {
    final p = entry.profile;
    final avatar = p['avatar_url']?.toString() ?? '';
    final name = (p['display_name'] ?? p['handle'] ?? 'عضو همسات').toString();
    final id = p['public_id']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .16))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF49371E),
          backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
          child: avatar.startsWith('https://') ? null :
            const Icon(Icons.person, color: HamsatColors.gold),
        ),
        title: Text(name, textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
        subtitle: Text(id.isEmpty ? 'عضو همسات' : 'ID: $id',
          style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: actions.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    );
  }
}

class _FriendsData {
  const _FriendsData(this.friends, this.incoming, this.outgoing);
  final List<_FriendEntry> friends, incoming, outgoing;
}

class _FriendEntry {
  const _FriendEntry(this.requestId, this.profile);
  final String requestId;
  final Map<String, dynamic> profile;
}
).hasMatch(digits);
                final matches = numeric
                  ? await client.from('profiles').select('id,display_name,handle')
                      .eq('public_id', int.parse(digits)).neq('id', currentId).limit(1)
                  : await client.from('profiles').select('id,display_name,handle')
                      .or('handle.ilike.%$query%,display_name.ilike.%$query%')
                      .neq('id', currentId).limit(1);
                final found = List<Map<String, dynamic>>.from(matches);
                if (found.isEmpty) {
                  if (mounted) _notice('لم نعثر على عضو بهذا الاسم أو الرقم.');
                  return;
                }
                final target = found.first;
                final targetId = target['id'].toString();
                final existing = await client.from('friend_requests')
                  .select('id,status,sender_id')
                  .or('and(sender_id.eq.$currentId,receiver_id.eq.$targetId),and(sender_id.eq.$targetId,receiver_id.eq.$currentId)')
                  .maybeSingle();
                if (existing != null && existing['status'] == 'accepted') {
                  if (mounted) _notice('هذا العضو موجود في قائمة أصدقائك.');
                  return;
                }
                if (existing != null && existing['status'] == 'pending') {
                  if (mounted) _notice('يوجد طلب صداقة معلّق بينكما بالفعل.');
                  return;
                }
                await client.from('friend_requests').insert({
                  'sender_id': currentId,
                  'receiver_id': targetId,
                });
                if (mounted) {
                  Navigator.pop(dialogContext);
                  _notice('تم إرسال طلب الصداقة.');
                  await _refresh();
                }
              } catch (error) {
                if (mounted) _notice('تعذر إرسال طلب الصداقة: $error');
              }
            },
            child: const Text('بحث وإرسال الطلب'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  void _notice(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), backgroundColor: HamsatColors.surface));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('الأصدقاء'),
      actions: [IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_FriendsData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل الأصدقاء\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _heading('طلبات واردة', data.incoming.length),
              if (data.incoming.isEmpty) _empty('لا توجد طلبات جديدة'),
              ...data.incoming.map((e) => _person(e, actions: [
                IconButton(tooltip: 'قبول', onPressed: () => _respond(e, true),
                  icon: const Icon(Icons.check_circle, color: HamsatColors.gold)),
                IconButton(tooltip: 'رفض', onPressed: () => _respond(e, false),
                  icon: const Icon(Icons.close_rounded, color: Colors.white54)),
              ])),
              const SizedBox(height: 18),
              _heading('طلبات مرسلة', data.outgoing.length),
              if (data.outgoing.isEmpty) _empty('لا توجد طلبات معلّقة'),
              ...data.outgoing.map((e) => _person(e)),
              const SizedBox(height: 18),
              _heading('قائمة الأصدقاء', data.friends.length),
              if (data.friends.isEmpty) _empty('لم تتم إضافة أصدقاء بعد'),
              ...data.friends.map((e) => _person(e)),
            ],
          );
        },
      ),
    ),
  );

  Widget _heading(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(children: [
      Expanded(child: Text(title, textDirection: TextDirection.rtl,
        style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 16, fontWeight: FontWeight.w800))),
      Text('$count', style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.bold)),
    ]),
  );

  Widget _empty(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(text, textDirection: TextDirection.rtl,
      style: const TextStyle(color: Colors.white54, fontSize: 12)),
  );

  Widget _person(_FriendEntry entry, {List<Widget> actions = const []}) {
    final p = entry.profile;
    final avatar = p['avatar_url']?.toString() ?? '';
    final name = (p['display_name'] ?? p['handle'] ?? 'عضو همسات').toString();
    final id = p['public_id']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .16))),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF49371E),
          backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
          child: avatar.startsWith('https://') ? null :
            const Icon(Icons.person, color: HamsatColors.gold),
        ),
        title: Text(name, textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
        subtitle: Text(id.isEmpty ? 'عضو همسات' : 'ID: $id',
          style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: actions.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    );
  }
}

class _FriendsData {
  const _FriendsData(this.friends, this.incoming, this.outgoing);
  final List<_FriendEntry> friends, incoming, outgoing;
}

class _FriendEntry {
  const _FriendEntry(this.requestId, this.profile);
  final String requestId;
  final Map<String, dynamic> profile;
}
