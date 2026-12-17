import 'package:flutter/material.dart';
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
          .order('created_at', ascending: false).limit(50),
    );
    if (rows.isEmpty) return [];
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
    if (body.isEmpty || _publishing) return;
    if (body.length > 500) {
      _notice('اللحظة يجب ألا تتجاوز 500 حرف.');
      return;
    }
    setState(() => _publishing = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      await HamsatSupabase.client.from('moments').insert({
        'user_id': user.id,
        'body': body,
      });
      _composer.clear();
      await _refresh();
      if (mounted) _notice('تم نشر لحظتك.');
    } catch (error) {
      if (mounted) _notice('تعذر نشر اللحظة: $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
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
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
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
        ),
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
  });

  final String id, userId, body, displayName, handle;
  final String? imageUrl, avatarUrl;
  final DateTime createdAt;
}
