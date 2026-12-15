import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import 'public_profile_screen.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});
  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  final _client = HamsatSupabase.client;
  final _search = TextEditingController();
  List<Map<String, dynamic>> _people = [];
  List<Map<String, dynamic>> _incoming = [];
  List<Map<String, dynamic>> _outgoing = [];
  List<Map<String, dynamic>> _friends = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadSocial();
  }

  Future<void> _loadSocial() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) return;
      final results = await Future.wait<dynamic>([
        _client
            .from('friend_requests')
            .select('id,sender_id,receiver_id,created_at')
            .eq('status', 'pending')
            .or('sender_id.eq.' + userId + ',receiver_id.eq.' + userId)
            .order('created_at', ascending: false)
            .then((value) => value),
        _client
            .from('friend_requests')
            .select('sender_id,receiver_id,created_at')
            .eq('status', 'accepted')
            .or('sender_id.eq.' + userId + ',receiver_id.eq.' + userId)
            .order('created_at', ascending: false),
      ]);
      final pending = (results[0] as List).cast<Map<String, dynamic>>();
      final accepted = (results[1] as List).cast<Map<String, dynamic>>();
      final ids = <String>{
        ...pending.map(
          (r) => r['sender_id'] == userId
              ? r['receiver_id'].toString()
              : r['sender_id'].toString(),
        ),
        ...accepted.map(
          (r) => r['sender_id'] == userId
              ? r['receiver_id'].toString()
              : r['sender_id'].toString(),
        ),
      }.toList();
      final profiles = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('profiles')
                    .select('id,public_id,handle,display_name,avatar_url')
                    .inFilter('id', ids))
                .cast<Map<String, dynamic>>();
      final byId = {for (final p in profiles) p['id'].toString(): p};
      if (mounted)
        setState(() {
          _incoming = pending
              .where((r) => r['receiver_id'] == userId)
              .map((r) => {...r, 'profile': byId[r['sender_id'].toString()]})
              .toList();
          _outgoing = pending
              .where((r) => r['sender_id'] == userId)
              .map((r) => {...r, 'profile': byId[r['receiver_id'].toString()]})
              .toList();
          _friends = accepted
              .map((r) {
                final id = r['sender_id'] == userId
                    ? r['receiver_id'].toString()
                    : r['sender_id'].toString();
                return byId[id];
              })
              .whereType<Map<String, dynamic>>()
              .toList();
        });
    } catch (_) {}
  }

  Future<void> _sendFriendRequest(Map<String, dynamic> person) async {
    if (person['friend_status'] == 'pending' ||
        person['friend_status'] == 'accepted')
      return;
    try {
      await _client.from('friend_requests').insert({
        'sender_id': _client.auth.currentUser?.id,
        'receiver_id': person['id'],
      });
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إرسال طلب الصداقة.')));
      await _loadSocial();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _respondFriend(Map<String, dynamic> request, bool accept) async {
    try {
      await _client
          .from('friend_requests')
          .update({
            'status': accept ? 'accepted' : 'rejected',
            'responded_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', request['id'])
          .eq('receiver_id', _client.auth.currentUser?.id ?? '');
      await _loadSocial();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _showSocial() async {
    await _loadSocial();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatApp.surface,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: DefaultTabController(
            length: 3,
            child: Column(
              children: [
                const TabBar(
                  tabs: [
                    Tab(text: 'الواردة'),
                    Tab(text: 'المرسلة'),
                    Tab(text: 'أصدقائي'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _incoming.isEmpty
                          ? const Center(child: Text('لا توجد طلبات واردة.'))
                          : ListView(
                              children: _incoming.map((r) {
                                final p =
                                    r['profile'] as Map<String, dynamic>? ?? {};
                                return ListTile(
                                  title: Text(
                                    p['display_name']?.toString() ?? 'عضو',
                                  ),
                                  subtitle: Text(
                                    'HAMSAT-' +
                                        (p['public_id'] ?? '')
                                            .toString()
                                            .padLeft(6, '0'),
                                  ),
                                  trailing: Wrap(
                                    children: [
                                      IconButton(
                                        onPressed: () {
                                          Navigator.pop(sheetContext);
                                          _respondFriend(r, true);
                                        },
                                        icon: const Icon(
                                          Icons.check_circle,
                                          color: Colors.greenAccent,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () {
                                          Navigator.pop(sheetContext);
                                          _respondFriend(r, false);
                                        },
                                        icon: const Icon(
                                          Icons.close,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                      _outgoing.isEmpty
                          ? const Center(child: Text('لا توجد طلبات مرسلة.'))
                          : ListView(
                              children: _outgoing.map((r) {
                                final p =
                                    r['profile'] as Map<String, dynamic>? ?? {};
                                return ListTile(
                                  title: Text(
                                    p['display_name']?.toString() ?? 'عضو',
                                  ),
                                  subtitle: Text(
                                    'بانتظار الرد · HAMSAT-' +
                                        (p['public_id'] ?? '')
                                            .toString()
                                            .padLeft(6, '0'),
                                  ),
                                );
                              }).toList(),
                            ),
                      _friends.isEmpty
                          ? const Center(child: Text('قائمة الأصدقاء فارغة.'))
                          : ListView(
                              children: _friends
                                  .map(
                                    (p) => ListTile(
                                      onTap: () {
                                        final friendId = p['id']?.toString();
                                        if (friendId == null ||
                                            friendId.isEmpty) {
                                          return;
                                        }
                                        Navigator.pop(sheetContext);
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) => PublicProfileScreen(
                                              userId: friendId,
                                            ),
                                          ),
                                        );
                                      },
                                      leading: CircleAvatar(
                                        backgroundImage:
                                            (p['avatar_url'] ?? '')
                                                .toString()
                                                .isNotEmpty
                                            ? NetworkImage(
                                                p['avatar_url'].toString(),
                                              )
                                            : null,
                                        child:
                                            (p['avatar_url'] ?? '')
                                                .toString()
                                                .isEmpty
                                            ? const Icon(Icons.person)
                                            : null,
                                      ),
                                      title: Text(
                                        p['display_name']?.toString() ?? 'عضو',
                                      ),
                                      subtitle: Text(
                                        'HAMSAT-' +
                                            (p['public_id'] ?? '')
                                                .toString()
                                                .padLeft(6, '0'),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _find() async {
    final term = _search.text.trim();
    if (term.length < 2) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final idText = term
          .toUpperCase()
          .replaceFirst(RegExp(r'^HAMSAT-?'), '')
          .replaceFirst('#', '');
      final isId = RegExp(r'^\d+$').hasMatch(idText);
      const profileFields =
          'id,public_id,handle,display_name,bio,country,vip_level,avatar_url,color';
      final matchingHandles = await _client
          .from('profiles')
          .select(profileFields)
          .ilike('handle', '%$term%')
          .neq('id', user.id)
          .limit(25);
      final matchingNames = await _client
          .from('profiles')
          .select(profileFields)
          .ilike('display_name', '%$term%')
          .neq('id', user.id)
          .limit(25);
      final unique = <String, Map<String, dynamic>>{};
      for (final row in [...matchingHandles, ...matchingNames]) {
        final handle = row['handle']?.toString() ?? '';
        if (handle.contains('@')) continue;
        unique[row['id'].toString()] = row;
      }
      if (isId) {
        final exactRows = await _client
            .from('profiles')
            .select(
              'id,public_id,handle,display_name,bio,country,vip_level,avatar_url,color',
            )
            .eq('public_id', int.parse(idText))
            .neq('id', user.id)
            .limit(1);
        for (final row in exactRows) {
          final handle = row['handle']?.toString() ?? '';
          if (!handle.contains('@')) unique[row['id'].toString()] = row;
        }
      }
      final ids = unique.keys.toList();
      final social = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('friend_requests')
                    .select('sender_id,receiver_id,status')
                    .inFilter('status', ['pending', 'accepted'])
                    .or(
                      ids
                          .map(
                            (id) =>
                                'and(sender_id.eq.' +
                                user.id +
                                ',receiver_id.eq.' +
                                id +
                                '),and(sender_id.eq.' +
                                id +
                                ',receiver_id.eq.' +
                                user.id +
                                ')',
                          )
                          .join(','),
                    ))
                .cast<Map<String, dynamic>>();
      final follows = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : await _client
                .from('user_follows')
                .select('followed_id')
                .eq('follower_id', user.id)
                .inFilter('followed_id', ids);
      final following = follows.map((x) => x['followed_id'].toString()).toSet();
      final friendStates = <String, String>{};
      for (final request in social) {
        final otherId = request['sender_id'] == user.id
            ? request['receiver_id'].toString()
            : request['sender_id'].toString();
        friendStates[otherId] = request['status'].toString();
      }
      if (mounted)
        setState(() {
          _people = unique.values
              .map(
                (p) => {
                  ...p,
                  'following': following.contains(p['id'].toString()),
                  'friend_status': friendStates[p['id'].toString()],
                },
              )
              .toList();
          _loading = false;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _toggleFollow(Map<String, dynamic> person) async {
    final userId = _client.auth.currentUser?.id;
    final targetId = person['id'].toString();
    final following = person['following'] == true;
    try {
      if (following) {
        await _client
            .from('user_follows')
            .delete()
            .eq('follower_id', userId ?? '')
            .eq('followed_id', targetId);
      } else {
        await _client.from('user_follows').insert({
          'follower_id': userId,
          'followed_id': targetId,
        });
      }
      if (mounted)
        setState(() {
          _people = _people
              .map(
                (p) =>
                    p['id'] == targetId ? {...p, 'following': !following} : p,
              )
              .toList();
        });
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('الأعضاء'),
      actions: [
        IconButton(
          tooltip: 'طلبات الصداقة والأصدقاء',
          onPressed: _showSocial,
          icon: Badge(
            label: Text(_incoming.length.toString()),
            isLabelVisible: _incoming.isNotEmpty,
            child: const Icon(Icons.people_alt_outlined),
          ),
        ),
      ],
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _search,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    hintText: 'اسم المستخدم أو HAMSAT ID',
                  ),
                  onSubmitted: (_) => _find(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _loading ? null : _find,
                icon: const Icon(Icons.search),
              ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: HamsatApp.gold),
                )
              : _error != null
              ? Center(child: Text(_error!, textAlign: TextAlign.center))
              : _people.isEmpty
              ? const Center(child: Text('ابحثي عن عضو بالاسم أو المعرّف.'))
              : ListView.separated(
                  itemCount: _people.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final p = _people[index];
                    final avatar = p['avatar_url']?.toString();
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: HamsatApp.teal,
                        backgroundImage: avatar != null && avatar.isNotEmpty
                            ? NetworkImage(avatar)
                            : null,
                        child: avatar == null || avatar.isEmpty
                            ? const Icon(Icons.person)
                            : null,
                      ),
                      title: Text(p['display_name']?.toString() ?? 'عضو'),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PublicProfileScreen(userId: p['id'].toString()),
                        ),
                      ),
                      subtitle: Text(
                        '@${p['handle'] ?? 'member'} · HAMSAT-${(p['public_id'] ?? '').toString().padLeft(6, '0')}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 11),
                      ),
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => _toggleFollow(p),
                            child: Text(
                              p['following'] == true ? 'متابَع' : 'متابعة',
                            ),
                          ),
                          TextButton(
                            onPressed:
                                p['friend_status'] == 'pending' ||
                                    p['friend_status'] == 'accepted'
                                ? null
                                : () => _sendFriendRequest(p),
                            child: Text(
                              p['friend_status'] == 'accepted'
                                  ? 'صديق'
                                  : p['friend_status'] == 'pending'
                                  ? 'قيد الانتظار'
                                  : 'إضافة صديق',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    ),
  );
}
