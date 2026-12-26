import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../profile/presentation/hamsat_public_profile_screen.dart';

class HamsatFriendsScreen extends StatefulWidget {
  const HamsatFriendsScreen({super.key});

  @override
  State<HamsatFriendsScreen> createState() => _HamsatFriendsScreenState();
}

class _HamsatFriendsScreenState extends State<HamsatFriendsScreen> {
  late Future<_FriendsData> _data;
  RealtimeChannel? _socialChannel;

  @override
  void initState() {
    super.initState();
    _data = _load();
    final userId = HamsatSupabase.client.auth.currentUser?.id;
    if (userId != null) {
      _socialChannel = HamsatSupabase.client.channel('flutter-social-$userId')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'friend_requests',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'sender_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'friend_requests',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'receiver_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'user_follows',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'follower_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..subscribe();
    }
  }

  @override
  void dispose() {
    final channel = _socialChannel;
    if (channel != null) HamsatSupabase.client.removeChannel(channel);
    super.dispose();
  }

  Future<_FriendsData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');

    final requests = await client
        .from('friend_requests')
        .select('id,sender_id,receiver_id,created_at')
        .eq('status', 'pending')
        .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
        .order('created_at', ascending: false);
    final accepted = await client
        .from('friend_requests')
        .select('sender_id,receiver_id,created_at')
        .eq('status', 'accepted')
        .or('sender_id.eq.${user.id},receiver_id.eq.${user.id}')
        .order('created_at', ascending: false);
    final followingRows = await client
        .from('user_follows')
        .select('followed_id,created_at')
        .eq('follower_id', user.id)
        .order('created_at', ascending: false);

    final requestRows = List<Map<String, dynamic>>.from(requests);
    final acceptedRows = List<Map<String, dynamic>>.from(accepted);
    final followRows = List<Map<String, dynamic>>.from(followingRows);
    final ids = <String>{};
    for (final row in [...requestRows, ...acceptedRows]) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      ids.add(sender == user.id ? receiver : sender);
    }
    for (final row in followRows) {
      ids.add(row['followed_id'].toString());
    }

    final profiles = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(await client
            .from('profiles')
            .select('id,public_id,handle,display_name,avatar_url,cover_url,country,age,vip_level,wealth_level,charisma_level,bio,equipped_profile_frame_id')
            .inFilter('id', ids.toList()));
    final byId = {for (final profile in profiles) profile['id'].toString(): profile};

    final incoming = <_FriendEntry>[];
    final outgoing = <_FriendEntry>[];
    final friends = <_FriendEntry>[];
    for (final row in requestRows) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      final otherId = sender == user.id ? receiver : sender;
      final profile = byId[otherId];
      if (profile == null) continue;
      final entry = _FriendEntry(row['id'].toString(), profile);
      if (receiver == user.id) {
        incoming.add(entry);
      } else {
        outgoing.add(entry);
      }
    }
    for (final row in acceptedRows) {
      final sender = row['sender_id'].toString();
      final receiver = row['receiver_id'].toString();
      final profile = byId[sender == user.id ? receiver : sender];
      if (profile != null) friends.add(_FriendEntry('', profile));
    }
    final following = <_FriendEntry>[];
    for (final row in followRows) {
      final profile = byId[row['followed_id'].toString()];
      if (profile != null) following.add(_FriendEntry('', profile));
    }
    return _FriendsData(friends, incoming, outgoing, following);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _unfollow(_FriendEntry entry) async {
    final user = HamsatSupabase.client.auth.currentUser;
    if (user == null) return;
    try {
      await HamsatSupabase.client
          .from('user_follows')
          .delete()
          .eq('follower_id', user.id)
          .eq('followed_id', entry.profile['id'].toString());
      await _refresh();
      if (mounted) _notice('تم إلغاء المتابعة.');
    } catch (error) {
      if (mounted) _notice('تعذر إلغاء المتابعة: $error');
    }
  }

  Future<void> _respond(_FriendEntry entry, bool accept) async {
    try {
      await HamsatSupabase.client.from('friend_requests').update({
        'status': accept ? 'accepted' : 'rejected',
        'responded_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', entry.requestId);
      await _refresh();
      if (mounted) {
        _notice(accept ? 'تم قبول طلب الصداقة.' : 'تم رفض الطلب.');
      }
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
        title: const Text(
          'إضافة صديق',
          style: TextStyle(color: HamsatColors.gold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'اسم العضو أو رقم ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () async {
              final query = controller.text.trim();
              if (query.length < 2) return;
              try {
                final client = HamsatSupabase.client;
                final currentId = client.auth.currentUser?.id;
                if (currentId == null) {
                  throw Exception('انتهت جلسة الدخول.');
                }
                final digits = query
                    .toUpperCase()
                    .replaceFirst(RegExp(r'^HAMSAT-?'), '')
                    .replaceFirst('#', '');
                final isNumeric = RegExp(r'^\d+$').hasMatch(digits);
                final matches = isNumeric
                    ? await client
                        .from('profiles')
                        .select('id,display_name,handle')
                        .eq('public_id', int.parse(digits))
                        .neq('id', currentId)
                        .limit(1)
                    : await client
                        .from('profiles')
                        .select('id,display_name,handle')
                        .or('handle.ilike.%$query%,display_name.ilike.%$query%')
                        .neq('id', currentId)
                        .limit(1);
                final found = List<Map<String, dynamic>>.from(matches);
                if (found.isEmpty) {
                  if (mounted) _notice('لم نعثر على عضو بهذا الاسم أو الرقم.');
                  return;
                }

                final targetId = found.first['id'].toString();
                final existingRows = await client
                    .from('friend_requests')
                    .select('id,status')
                    .or(
                      'and(sender_id.eq.$currentId,receiver_id.eq.$targetId),'
                      'and(sender_id.eq.$targetId,receiver_id.eq.$currentId)',
                    )
                    .order('created_at', ascending: false)
                    .limit(1);
                final existing = List<Map<String, dynamic>>.from(existingRows);
                if (existing.isNotEmpty &&
                    existing.first['status'] == 'accepted') {
                  if (mounted) {
                    Navigator.pop(dialogContext);
                    _notice('هذا العضو موجود في قائمة أصدقائك.');
                  }
                  return;
                }
                if (existing.isNotEmpty &&
                    existing.first['status'] == 'pending') {
                  if (mounted) {
                    Navigator.pop(dialogContext);
                    _notice('يوجد طلب صداقة معلّق بينكما بالفعل.');
                  }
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

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: HamsatColors.surface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: HamsatColors.background,
        appBar: AppBar(
          backgroundColor: HamsatColors.scaffoldTop,
          foregroundColor: HamsatColors.gold,
          title: const Text('الأصدقاء'),
          actions: [
            IconButton(
              tooltip: 'إضافة صديق',
              onPressed: _findFriend,
              icon: const Icon(Icons.person_add_alt_1_rounded),
            ),
            IconButton(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: HamsatColors.gold,
          onRefresh: _refresh,
          child: FutureBuilder<_FriendsData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(color: HamsatColors.gold),
                );
              }
              if (snapshot.hasError) {
                return ListView(
                  children: [
                    const SizedBox(height: 100),
                    Center(
                      child: Text(
                        'تعذر تحميل الأصدقاء\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                );
              }
              final data = snapshot.data!;
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _heading('طلبات واردة', data.incoming.length),
                  if (data.incoming.isEmpty) _empty('لا توجد طلبات جديدة'),
                  ...data.incoming.map(
                    (entry) => _person(entry, actions: [
                      IconButton(
                        tooltip: 'قبول',
                        onPressed: () => _respond(entry, true),
                        icon: const Icon(
                          Icons.check_circle,
                          color: HamsatColors.gold,
                        ),
                      ),
                      IconButton(
                        tooltip: 'رفض',
                        onPressed: () => _respond(entry, false),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white54,
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  _heading('طلبات مرسلة', data.outgoing.length),
                  if (data.outgoing.isEmpty) _empty('لا توجد طلبات معلّقة'),
                  ...data.outgoing.map((entry) => _person(entry)),
                  const SizedBox(height: 18),
                  _heading('قائمة الأصدقاء', data.friends.length),
                  if (data.friends.isEmpty) _empty('لم تتم إضافة أصدقاء بعد'),
                  ...data.friends.map((entry) => _person(entry)),
                  const SizedBox(height: 18),
                  _heading('أتابعهم', data.following.length),
                  if (data.following.isEmpty) _empty('لا تتابع أي عضو حالياً'),
                  ...data.following.map(
                    (entry) => _person(entry, actions: [
                      TextButton(
                        onPressed: () => _unfollow(entry),
                        child: const Text(
                          'إلغاء المتابعة',
                          style: TextStyle(color: HamsatColors.gold, fontSize: 11),
                        ),
                      ),
                    ]),
                  ),
                ],
              );
            },
          ),
        ),
      );

  Widget _heading(String title, int count) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: Color(0xFFF4E7CC),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              '$count',
              style: const TextStyle(
                color: HamsatColors.gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  Widget _empty(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(
          text,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white54, fontSize: 12),
        ),
      );

  Widget _person(_FriendEntry entry, {List<Widget> actions = const []}) {
    final profile = entry.profile;
    final avatar = profile['avatar_url']?.toString() ?? '';
    final name = (profile['display_name'] ??
            profile['handle'] ??
            'عضو همسات')
        .toString();
    final id = profile['public_id']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: HamsatColors.gold.withValues(alpha: .16),
        ),
      ),
      child: ListTile(
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => HamsatPublicProfileScreen(profile: profile),
        )),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF49371E),
          backgroundImage:
              avatar.startsWith('https://') ? NetworkImage(avatar) : null,
          child: avatar.startsWith('https://')
              ? null
              : const Icon(Icons.person, color: HamsatColors.gold),
        ),
        title: Text(
          name,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            color: Color(0xFFF4E7CC),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(
          id.isEmpty ? 'عضو همسات' : 'ID: $id',
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
        trailing: actions.isEmpty
            ? null
            : Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    );
  }
}

class _FriendsData {
  const _FriendsData(this.friends, this.incoming, this.outgoing, this.following);

  final List<_FriendEntry> friends;
  final List<_FriendEntry> incoming;
  final List<_FriendEntry> outgoing;
  final List<_FriendEntry> following;
}

class _FriendEntry {
  const _FriendEntry(this.requestId, this.profile);

  final String requestId;
  final Map<String, dynamic> profile;
}
