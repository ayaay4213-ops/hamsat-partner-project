import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class PeopleScreen extends StatefulWidget {
  const PeopleScreen({super.key});
  @override
  State<PeopleScreen> createState() => _PeopleScreenState();
}

class _PeopleScreenState extends State<PeopleScreen> {
  final _client = HamsatSupabase.client;
  final _search = TextEditingController();
  List<Map<String, dynamic>> _people = [];
  bool _loading = false;
  String? _error;

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  Future<void> _find() async {
    final term = _search.text.trim();
    if (term.length < 2) return;
    setState(() { _loading = true; _error = null; });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final idText = term.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '').replaceFirst('#', '');
      final isId = RegExp(r'^\d+$').hasMatch(idText);
      final sanitized = term.replaceAll(RegExp(r'[,()%]'), '');
      final primaryRows = await _client.from('profiles')
        .select('id,public_id,handle,display_name,bio,country,vip_level,avatar_url,color')
        .or('handle.ilike.%$sanitized%,display_name.ilike.%$sanitized%')
        .neq('id', user.id).limit(25);
      final unique = <String, Map<String, dynamic>>{};
      for (final row in primaryRows) {
        final handle = row['handle']?.toString() ?? '';
        if (handle.contains('@')) continue;
        unique[row['id'].toString()] = row;
      }
      if (isId) {
        final exactRows = await _client.from('profiles')
          .select('id,public_id,handle,display_name,bio,country,vip_level,avatar_url,color')
          .eq('public_id', int.parse(idText)).neq('id', user.id).limit(1);
        for (final row in exactRows) {
          final handle = row['handle']?.toString() ?? '';
          if (!handle.contains('@')) unique[row['id'].toString()] = row;
        }
      }
      final ids = unique.keys.toList();
      final follows = ids.isEmpty ? <Map<String, dynamic>>[] : await _client.from('user_follows')
        .select('followed_id').eq('follower_id', user.id).inFilter('followed_id', ids);
      final following = follows.map((x) => x['followed_id'].toString()).toSet();
      if (mounted) setState(() {
        _people = unique.values.map((p) => {...p, 'following': following.contains(p['id'].toString())}).toList();
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _toggleFollow(Map<String, dynamic> person) async {
    final userId = _client.auth.currentUser?.id;
    final targetId = person['id'].toString();
    final following = person['following'] == true;
    try {
      if (following) {
        await _client.from('user_follows').delete().eq('follower_id', userId ?? '').eq('followed_id', targetId);
      } else {
        await _client.from('user_follows').insert({'follower_id': userId, 'followed_id': targetId});
      }
      if (mounted) setState(() {
        _people = _people.map((p) => p['id'] == targetId ? {...p, 'following': !following} : p).toList();
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الأعضاء')),
    body: Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Expanded(child: TextField(controller: _search, textDirection: TextDirection.ltr, decoration: const InputDecoration(hintText: 'اسم المستخدم أو HAMSAT ID'), onSubmitted: (_) => _find())),
          const SizedBox(width: 8),
          IconButton.filled(onPressed: _loading ? null : _find, icon: const Icon(Icons.search)),
        ]),
      ),
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null ? Center(child: Text(_error!, textAlign: TextAlign.center))
        : _people.isEmpty ? const Center(child: Text('ابحثي عن عضو بالاسم أو المعرّف.'))
        : ListView.separated(
          itemCount: _people.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, index) {
            final p = _people[index];
            final avatar = p['avatar_url']?.toString();
            return ListTile(
              leading: CircleAvatar(backgroundColor: HamsatApp.teal, backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar == null || avatar.isEmpty ? const Icon(Icons.person) : null),
              title: Text(p['display_name']?.toString() ?? 'عضو'),
              subtitle: Text('@${p['handle'] ?? 'member'} · HAMSAT-${(p['public_id'] ?? '').toString().padLeft(6, '0')}', textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 11)),
              trailing: TextButton(onPressed: () => _toggleFollow(p), child: Text(p['following'] == true ? 'متابَع' : 'متابعة')),
            );
          },
        )),
    ]),
  );
}
