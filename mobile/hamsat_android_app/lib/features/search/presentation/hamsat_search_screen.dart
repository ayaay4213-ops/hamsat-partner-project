import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../profile/presentation/hamsat_public_profile_screen.dart';

class HamsatSearchScreen extends StatefulWidget {
  const HamsatSearchScreen({super.key});

  @override
  State<HamsatSearchScreen> createState() => _HamsatSearchScreenState();
}

class _HamsatSearchScreenState extends State<HamsatSearchScreen> {
  final _controller = TextEditingController();
  Future<List<Map<String, dynamic>>>? _results;
  bool _searched = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String value) async {
    final term = value.trim().replaceAll(RegExp(r'[,()%]'), ' ');
    if (term.length < 2) {
      setState(() {
        _searched = false;
        _results = null;
      });
      return;
    }
    setState(() {
      _searched = true;
      _results = _loadUsers(term);
    });
  }

  Future<List<Map<String, dynamic>>> _loadUsers(String term) async {
    final client = HamsatSupabase.client;
    final currentUserId = client.auth.currentUser?.id;
    final rows = <Map<String, dynamic>>[];
    final people = await client
        .from('profiles')
        .select('id,public_id,handle,display_name,avatar_url,cover_url,country,age,vip_level,wealth_level,charisma_level,bio')
        .or('handle.ilike.%$term%,display_name.ilike.%$term%')
        .neq('id', currentUserId ?? '')
        .limit(30);
    rows.addAll(List<Map<String, dynamic>>.from(people));

    final normalizedId = term.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '').replaceFirst('#', '');
    if (RegExp(r'^\d+$').hasMatch(normalizedId)) {
      final publicId = await client
          .from('profiles')
          .select('id,public_id,handle,display_name,avatar_url,country,vip_level,bio')
          .eq('public_id', int.parse(normalizedId))
          .neq('id', currentUserId ?? '')
          .limit(30);
      final known = rows.map((row) => row['id'].toString()).toSet();
      for (final row in List<Map<String, dynamic>>.from(publicId)) {
        if (known.add(row['id'].toString())) rows.add(row);
      }
    }
    return rows;
  }

  Future<void> _sendFriendRequest(Map<String, dynamic> person) async {
    final client = HamsatSupabase.client;
    final currentId = client.auth.currentUser?.id;
    final targetId = person['id']?.toString();
    if (currentId == null || targetId == null || targetId.isEmpty) return;
    try {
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
      if (existing.isNotEmpty) {
        final status = existing.first['status'];
        _notice(status == 'accepted'
            ? 'هذا العضو موجود في قائمة أصدقائك.'
            : status == 'pending'
                ? 'يوجد طلب صداقة معلّق بالفعل.'
                : 'يوجد طلب سابق؛ حدّث القائمة قبل إعادة الإرسال.');
        return;
      }
      await client.from('friend_requests').insert({
        'sender_id': currentId,
        'receiver_id': targetId,
      });
      if (mounted) _notice('تم إرسال طلب الصداقة.');
    } catch (error) {
      if (mounted) _notice('تعذر إرسال طلب الصداقة: $error');
    }
  }

  Future<void> _toggleFollow(Map<String, dynamic> person) async {
    final client = HamsatSupabase.client;
    final currentId = client.auth.currentUser?.id;
    final targetId = person['id']?.toString();
    if (currentId == null || targetId == null || targetId.isEmpty) return;
    try {
      final existing = await client.from('user_follows')
          .select('followed_id')
          .eq('follower_id', currentId)
          .eq('followed_id', targetId)
          .maybeSingle();
      if (existing == null) {
        await client.from('user_follows').upsert({
          'follower_id': currentId,
          'followed_id': targetId,
        }, onConflict: 'follower_id,followed_id', ignoreDuplicates: true);
        if (mounted) _notice('بدأت متابعة هذا العضو.');
      } else {
        await client.from('user_follows').delete()
            .eq('follower_id', currentId)
            .eq('followed_id', targetId);
        if (mounted) _notice('تم إلغاء المتابعة.');
      }
    } catch (error) {
      if (mounted) _notice('تعذر تحديث المتابعة: $error');
    }
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: HamsatColors.surface),
    );
  }

  Future<void> _openMember(Map<String, dynamic> person) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HamsatPublicProfileScreen(profile: person),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        backgroundColor: HamsatColors.scaffoldTop,
        foregroundColor: HamsatColors.gold,
        title: const Text('البحث عن الأعضاء'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textDirection: TextDirection.rtl,
              textInputAction: TextInputAction.search,
              onSubmitted: _search,
              style: const TextStyle(color: Color(0xFFF4E7CC)),
              decoration: InputDecoration(
                hintText: 'الاسم أو المعرّف أو HAMSAT-ID',
                hintStyle: const TextStyle(color: Color(0xFF9F927D), fontSize: 13),
                prefixIcon: const Icon(Icons.search_rounded, color: HamsatColors.gold),
                suffixIcon: IconButton(
                  tooltip: 'مسح',
                  onPressed: () {
                    _controller.clear();
                    setState(() {
                      _results = null;
                      _searched = false;
                    });
                  },
                  icon: const Icon(Icons.close_rounded, color: Color(0xFFB8AA91)),
                ),
                filled: true,
                fillColor: const Color(0xFF211A12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .25)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .25)),
                ),
              ),
            ),
          ),
          Expanded(
            child: !_searched
                ? const Center(
                    child: Text('اكتبي حرفين على الأقل ثم اضغطي بحث',
                      style: TextStyle(color: Color(0xFFB8AA91))),
                  )
                : FutureBuilder<List<Map<String, dynamic>>>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(
                          child: CircularProgressIndicator(color: HamsatColors.gold),
                        );
                      }
                      if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text('تعذر إتمام البحث: ${snapshot.error}',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Color(0xFFE7CBA1))),
                          ),
                        );
                      }
                      final users = snapshot.data ?? [];
                      if (users.isEmpty) {
                        return const Center(
                          child: Text('لم نعثر على أعضاء بهذا الاسم أو المعرّف.',
                            style: TextStyle(color: Color(0xFFB8AA91))),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                        itemCount: users.length,
                        separatorBuilder: (_, __) => Divider(
                          color: HamsatColors.gold.withValues(alpha: .12), height: 1,
                        ),
                        itemBuilder: (context, index) {
                          final user = users[index];
                          final name = (user['display_name'] ?? user['handle'] ?? 'عضو همسات').toString();
                          final handle = (user['handle'] ?? '').toString();
                          final avatar = user['avatar_url']?.toString();
                          final publicId = (user['public_id'] ?? '').toString();
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor: HamsatColors.gold.withValues(alpha: .13),
                              backgroundImage: avatar != null && avatar.isNotEmpty
                                  ? NetworkImage(avatar) : null,
                              child: avatar == null || avatar.isEmpty
                                  ? const Icon(Icons.person_rounded, color: HamsatColors.gold)
                                  : null,
                            ),
                            title: Text(name,
                              style: const TextStyle(color: Color(0xFFF4E7CC),
                                fontWeight: FontWeight.w700)),
                            subtitle: Text(
                              [if (handle.isNotEmpty) '@$handle', if (publicId.isNotEmpty) 'ID: $publicId']
                                  .join('  ·  '),
                              style: const TextStyle(color: Color(0xFFB8AA91), fontSize: 12),
                            ),
                            onTap: () => _openMember(user),
                            trailing: IconButton(
                              tooltip: 'عرض الملف وإجراءات العضو',
                              onPressed: () => _openMember(user),
                              icon: const Icon(Icons.chevron_left_rounded,
                                color: HamsatColors.gold),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
