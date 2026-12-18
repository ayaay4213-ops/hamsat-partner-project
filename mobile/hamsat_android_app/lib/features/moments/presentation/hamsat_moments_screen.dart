import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatMomentsScreen extends StatefulWidget {
  const HamsatMomentsScreen({super.key, this.session});

  final Session? session;

  @override
  State<HamsatMomentsScreen> createState() => _HamsatMomentsScreenState();
}

class _HamsatMomentsScreenState extends State<HamsatMomentsScreen> {
  final _composer = TextEditingController();
  late Future<List<_Moment>> _feed;
  bool _publishing = false;
  XFile? _pickedImage;
  final ImagePicker _imagePicker = ImagePicker();
  final Set<String> _likedMomentIds = {};

  @override
  void initState() {
    super.initState();
    _feed = _loadFeed();
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<List<_Moment>> _loadFeed() async {
    final client = HamsatSupabase.client;
    final rows = List<Map<String, dynamic>>.from(
      await client.from('moments').select('id,user_id,body,image_url,created_at')
          .eq('is_hidden', false)
          .order('created_at', ascending: false).limit(50),
    );
    if (rows.isEmpty) return [];
    final momentIds = rows.map((row) => row['id'].toString()).toList();
    final currentUserId = client.auth.currentUser?.id;
    final likeRows = List<Map<String, dynamic>>.from(await client
      .from('moment_likes')
      .select('moment_id,user_id')
      .inFilter('moment_id', momentIds));
    final likeCounts = <String, int>{};
    final likedIds = <String>{};
    for (final like in likeRows) {
      final momentId = like['moment_id'].toString();
      likeCounts[momentId] = (likeCounts[momentId] ?? 0) + 1;
      if (like['user_id'] == currentUserId) likedIds.add(momentId);
    }
    _likedMomentIds
      ..clear()
      ..addAll(likedIds);
    final ids = rows.map((row) => row['user_id']).whereType<String>().toSet().toList();
    final people = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            await client.from('profiles')
                .select('id,display_name,handle,avatar_url,public_id')
                .inFilter('id', ids),
          );
    final byId = {for (final person in people) person['id']: person};
    return rows.map((row) {
      final person = byId[row['user_id']] ?? <String, dynamic>{};
      return _Moment(
        id: row['id'].toString(),
        userId: row['user_id'].toString(),
        body: (row['body'] ?? '').toString(),
        imageUrl: row['image_url']?.toString(),
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
        displayName: (person['display_name'] ?? 'عضو همسات').toString(),
        handle: (person['handle'] ?? '').toString(),
        avatarUrl: person['avatar_url']?.toString(),
        likesCount: likeCounts[row['id'].toString()] ?? 0,
        likedByMe: likedIds.contains(row['id'].toString()),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    final next = _loadFeed();
    setState(() => _feed = next);
    await next;
  }

  Future<void> _publish() async {
    final body = _composer.text.trim();
    if ((body.isEmpty && _pickedImage == null) || _publishing) return;
    if (body.length > 500) {
      _notice('اللحظة يجب ألا تتجاوز 500 حرف.');
      return;
    }
    setState(() => _publishing = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      String? imageUrl;
      final selectedImage = _pickedImage;
      if (selectedImage != null) {
        final storagePath = '${user.id}/moments/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await HamsatSupabase.client.storage.from('hamsat-media').upload(
          storagePath,
          File(selectedImage.path),
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
        );
        imageUrl = HamsatSupabase.client.storage.from('hamsat-media').getPublicUrl(storagePath);
      }
      await HamsatSupabase.client.from('moments').insert({
        'user_id': user.id,
        'body': body,
        if (imageUrl != null) 'image_url': imageUrl,
      });
      _composer.clear();
      setState(() => _pickedImage = null);
      await _refresh();
      if (mounted) _notice('تم نشر لحظتك.');
    } catch (error) {
      if (mounted) _notice('تعذر نشر اللحظة: $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 78,
        maxWidth: 1440,
      );
      if (image != null && mounted) setState(() => _pickedImage = image);
    } catch (error) {
      if (mounted) _notice('تعذر اختيار الصورة: $error');
    }
  }

  Future<void> _toggleLike(_Moment moment) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final wasLiked = _likedMomentIds.contains(moment.id);
    setState(() {
      if (wasLiked) {
        _likedMomentIds.remove(moment.id);
      } else {
        _likedMomentIds.add(moment.id);
      }
    });
    try {
      if (wasLiked) {
        await client.from('moment_likes').delete()
          .eq('moment_id', moment.id).eq('user_id', user.id);
      } else {
        await client.from('moment_likes').insert({
          'moment_id': moment.id,
          'user_id': user.id,
        });
      }
      await _refresh();
    } catch (error) {
      if (mounted) {
        setState(() {
          if (wasLiked) {
            _likedMomentIds.add(moment.id);
          } else {
            _likedMomentIds.remove(moment.id);
          }
        });
        _notice('تعذر تحديث الإعجاب: $error');
      }
    }
  }

  Future<void> _openComments(_Moment moment) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF17120D),
      builder: (_) => HamsatMomentCommentsSheet(momentId: moment.id),
    );
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        backgroundColor: HamsatColors.background,
        foregroundColor: HamsatColors.gold,
        title: const Text('لحظات همسات'),
      ),
      body: RefreshIndicator(
        color: HamsatColors.gold,
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            _composerCard(),
            const SizedBox(height: 18),
            FutureBuilder<List<_Moment>>(
              future: _feed,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator(color: HamsatColors.gold)),
                  );
                }
                if (snapshot.hasError) {
                  return _emptyState('تعذر تحميل اللحظات', 'اسحبي للأسفل للمحاولة مجدداً.');
                }
                final moments = snapshot.data ?? [];
                if (moments.isEmpty) {
                  return _emptyState('لا توجد لحظات بعد', 'كوني أول من يشارك لحظة مع المجتمع.');
                }
                return Column(
                  children: moments.map((moment) => Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: _momentCard(moment),
                  )).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _composerCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF211A12),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('شاركي لحظتك', textDirection: TextDirection.rtl,
            style: TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(
          controller: _composer,
          maxLength: 500,
          maxLines: 3,
          minLines: 2,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'بماذا تفكرين اليوم؟',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: .45)),
            filled: true,
            fillColor: const Color(0xFF17120D),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
        if (_pickedImage != null) ...[
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(_pickedImage!.path), height: 150,
              width: double.infinity, fit: BoxFit.cover),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _pickedImage = null),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('إزالة الصورة'),
            ),
          ),
        ],
        Row(children: [
          OutlinedButton.icon(
            onPressed: _publishing ? null : _pickImage,
            icon: const Icon(Icons.image_outlined),
            label: const Text('إرفاق صورة'),
            style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: _publishing ? null : _publish,
            icon: _publishing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded, size: 17),
            label: const Text('نشر اللحظة'),
            style: FilledButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
      ],
    ),
  );

  Widget _momentCard(_Moment moment) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFF211A12),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: const Color(0xFF49371E),
              backgroundImage: moment.avatarUrl != null ? NetworkImage(moment.avatarUrl!) : null,
              child: moment.avatarUrl == null
                  ? const Icon(Icons.person_rounded, color: HamsatColors.gold)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(moment.displayName, style: const TextStyle(
                  color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700,
                )),
                Text(
                  moment.handle.isEmpty ? _dateLabel(moment.createdAt) : '@${moment.handle} · ${_dateLabel(moment.createdAt)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: .48), fontSize: 10),
                ),
              ]),
            ),
          ],
        ),
        if (moment.body.isNotEmpty) ...[
          const SizedBox(height: 13),
          Text(moment.body, textDirection: TextDirection.rtl,
              style: const TextStyle(color: Color(0xFFE9DFC9), height: 1.6)),
        ],
        if (moment.imageUrl != null && moment.imageUrl!.isNotEmpty) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Image.network(moment.imageUrl!, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 90, child: Center(child: Icon(Icons.broken_image_outlined, color: HamsatColors.gold)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(children: [
          TextButton.icon(
            onPressed: () => _toggleLike(moment),
            icon: Icon(moment.likedByMe ? Icons.favorite : Icons.favorite_border,
              color: moment.likedByMe ? Colors.redAccent : HamsatColors.gold, size: 19),
            label: Text('${moment.likesCount + (moment.likedByMe != _likedMomentIds.contains(moment.id) ? (_likedMomentIds.contains(moment.id) ? 1 : -1) : 0)}',
              style: const TextStyle(color: Color(0xFFE9DFC9))),
          ),
          TextButton.icon(
            onPressed: () => _openComments(moment),
            icon: const Icon(Icons.mode_comment_outlined, color: HamsatColors.gold, size: 18),
            label: const Text('التعليقات', style: TextStyle(color: Color(0xFFE9DFC9))),
          ),
        ]),
      ],
    ),
  );

  Widget _emptyState(String title, String detail) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 42),
    child: Column(children: [
      const Icon(Icons.auto_awesome_rounded, color: HamsatColors.gold, size: 38),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(detail, textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: .52), fontSize: 12)),
    ]),
  );

  String _dateLabel(DateTime date) {
    final delta = DateTime.now().difference(date);
    if (delta.inMinutes < 1) return 'الآن';
    if (delta.inHours < 1) return 'منذ ${delta.inMinutes} د';
    if (delta.inDays < 1) return 'منذ ${delta.inHours} س';
    return 'منذ ${delta.inDays} يوم';
  }
}

class _Moment {
  const _Moment({
    required this.id,
    required this.userId,
    required this.body,
    required this.imageUrl,
    required this.createdAt,
    required this.displayName,
    required this.handle,
    required this.avatarUrl,
    required this.likesCount,
    required this.likedByMe,
  });

  final String id, userId, body, displayName, handle;
  final String? imageUrl, avatarUrl;
  final DateTime createdAt;
  final int likesCount;
  final bool likedByMe;
}

class HamsatMomentCommentsSheet extends StatefulWidget {
  const HamsatMomentCommentsSheet({super.key, required this.momentId});
  final String momentId;

  @override
  State<HamsatMomentCommentsSheet> createState() => _HamsatMomentCommentsSheetState();
}

class _HamsatMomentCommentsSheetState extends State<HamsatMomentCommentsSheet> {
  final _comment = TextEditingController();
  late Future<List<Map<String, dynamic>>> _comments;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _comments = _loadComments();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadComments() async {
    final client = HamsatSupabase.client;
    final rows = List<Map<String, dynamic>>.from(await client
      .from('moment_comments')
      .select('id,user_id,body,created_at')
      .eq('moment_id', widget.momentId)
      .order('created_at', ascending: true)
      .limit(100));
    final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      List<Map<String, dynamic>>.from(await client.from('profiles')
        .select('id,display_name,avatar_url')
        .inFilter('id', ids));
    final byId = {for (final p in profiles) p['id'].toString(): p};
    return rows.map((r) => {...r, 'profile': byId[r['user_id'].toString()]}).toList();
  }

  Future<void> _send() async {
    final body = _comment.text.trim();
    final user = HamsatSupabase.client.auth.currentUser;
    if (body.isEmpty || user == null || _sending) return;
    if (body.length > 500) return;
    setState(() => _sending = true);
    try {
      await HamsatSupabase.client.from('moment_comments').insert({
        'moment_id': widget.momentId,
        'user_id': user.id,
        'body': body,
      });
      _comment.clear();
      final next = _loadComments();
      setState(() => _comments = next);
      await next;
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال التعليق: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.of(context).size.height * .72,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const Expanded(child: Text('تعليقات اللحظة', style: TextStyle(
              color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 17))),
            IconButton(onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: Colors.white70)),
          ]),
        ),
        Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _comments,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
            }
            if (snapshot.hasError) {
              return Center(child: Text('تعذر تحميل التعليقات: ${snapshot.error}',
                style: const TextStyle(color: Colors.white70)));
            }
            final rows = snapshot.data ?? [];
            if (rows.isEmpty) return const Center(child: Text('لا توجد تعليقات بعد',
              style: TextStyle(color: Colors.white54)));
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                final profile = row['profile'] as Map<String, dynamic>?;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFF49371E),
                    backgroundImage: profile?['avatar_url'] != null
                      ? NetworkImage(profile!['avatar_url'].toString()) : null,
                    child: profile?['avatar_url'] == null
                      ? const Icon(Icons.person, color: HamsatColors.gold) : null,
                  ),
                  title: Text((profile?['display_name'] ?? 'عضو').toString(),
                    style: const TextStyle(color: Color(0xFFF4E7CC))),
                  subtitle: Text(row['body'].toString(),
                    style: const TextStyle(color: Colors.white70)),
                );
              },
            );
          },
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _comment,
              maxLength: 500,
              maxLines: 2,
              textDirection: TextDirection.rtl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'اكتبي تعليقك...',
                counterText: '',
              ),
            )),
            IconButton(
              onPressed: _sending ? null : _send,
              icon: _sending
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: HamsatColors.gold))
                : const Icon(Icons.send_rounded, color: HamsatColors.gold),
            ),
          ]),
        ),
      ]),
    ),
  );
}
