import 'package:flutter/material.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key});
  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _moments = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final rows = await _client.from('moments').select('*').order('created_at', ascending: false).limit(30);
      final ids = rows.map((m) => m['user_id'].toString()).toSet().toList();
      final userId = _client.auth.currentUser?.id;
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : await _client.from('profiles')
        .select('id,display_name,handle,avatar_url').inFilter('id', ids);
      final momentIds = rows.map((m) => m['id'].toString()).toList();
      final likes = momentIds.isEmpty ? <Map<String, dynamic>>[] : await _client.from('moment_likes')
        .select('moment_id,user_id').inFilter('moment_id', momentIds);
      final comments = momentIds.isEmpty ? <Map<String, dynamic>>[] : await _client.from('moment_comments')
        .select('moment_id').inFilter('moment_id', momentIds);
      final byId = {for (final p in profiles) p['id'].toString(): p};
      final mapped = rows.map((m) {
        final momentLikes = likes.where((x) => x['moment_id'] == m['id']).toList();
        return <String, dynamic>{
          ...m,
          'profile': byId[m['user_id'].toString()] ?? {'display_name': 'عضو'},
          'likes_count': momentLikes.length,
          'liked_by_me': momentLikes.any((x) => x['user_id'] == userId),
          'comments_count': comments.where((x) => x['moment_id'] == m['id']).length,
        };
      }).toList();
      if (mounted) setState(() { _moments = mapped; _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _create() async {
    final controller = TextEditingController();
    final body = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('لحظة جديدة'),
      content: TextField(controller: controller, maxLength: 500, maxLines: 4, decoration: const InputDecoration(hintText: 'شاركينا لحظتك...')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('نشر'))],
    ));
    controller.dispose();
    if ((body ?? '').isEmpty) return;
    try {
      await _client.from('moments').insert({'user_id': _client.auth.currentUser?.id, 'body': body});
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> moment) async {
    final userId = _client.auth.currentUser?.id;
    try {
      if (moment['liked_by_me'] == true) {
        await _client.from('moment_likes').delete().eq('moment_id', moment['id']).eq('user_id', userId ?? '');
      } else {
        await _client.from('moment_likes').insert({'moment_id': moment['id'], 'user_id': userId});
      }
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _comment(Map<String, dynamic> moment) async {
    final controller = TextEditingController();
    final body = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('إضافة تعليق'),
      content: TextField(controller: controller, maxLength: 500, decoration: const InputDecoration(hintText: 'اكتبي تعليقك')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('إرسال'))],
    ));
    controller.dispose();
    if ((body ?? '').isEmpty) return;
    try {
      final allowed = await _client.rpc('hamsat_can_comment_on_moment', params: {'p_moment_id': moment['id'], 'p_user_id': _client.auth.currentUser?.id});
      if (allowed != true) throw Exception('التعليقات غير متاحة على هذه اللحظة.');
      await _client.from('moment_comments').insert({'moment_id': moment['id'], 'user_id': _client.auth.currentUser?.id, 'body': body});
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('لحظات')),
    floatingActionButton: FloatingActionButton(backgroundColor: HamsatApp.gold, foregroundColor: Colors.black, onPressed: _create, child: const Icon(Icons.add)),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
      : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('تعذّر تحميل اللحظات'), Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.white54)), TextButton(onPressed: _load, child: const Text('إعادة المحاولة'))]))
      : RefreshIndicator(onRefresh: _load, child: _moments.isEmpty
        ? ListView(children: const [SizedBox(height: 180), Center(child: Text('لا توجد لحظات منشورة بعد.'))])
        : ListView.builder(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
          itemCount: _moments.length,
          itemBuilder: (context, index) {
            final m = _moments[index];
            final profile = m['profile'] as Map<String, dynamic>;
            final avatar = profile['avatar_url']?.toString();
            final image = m['image_url']?.toString();
            return Card(
              color: HamsatApp.surface,
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    CircleAvatar(backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar == null || avatar.isEmpty ? const Icon(Icons.person) : null),
                    const SizedBox(width: 10),
                    Expanded(child: Text(profile['display_name']?.toString() ?? 'عضو', style: const TextStyle(fontWeight: FontWeight.bold))),
                  ]),
                  if ((m['body'] ?? '').toString().isNotEmpty) Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text(m['body'].toString())),
                  if (image != null && image.startsWith('http')) ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(image, width: double.infinity, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink())),
                  if (m['video_url'] != null) const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Row(children: [Icon(Icons.play_circle_outline, color: HamsatApp.gold), SizedBox(width: 6), Text('لحظة فيديو', style: TextStyle(color: Colors.white60))])),
                  const Divider(height: 22),
                  Row(children: [
                    TextButton.icon(onPressed: () => _toggleLike(m), icon: Icon(m['liked_by_me'] == true ? Icons.favorite : Icons.favorite_border, color: m['liked_by_me'] == true ? Colors.pinkAccent : HamsatApp.gold), label: Text('${m['likes_count'] ?? 0}')),
                    TextButton.icon(onPressed: () => _comment(m), icon: const Icon(Icons.mode_comment_outlined), label: Text('${m['comments_count'] ?? 0}')),
                  ]),
                ]),
              ),
            );
          },
        )),
  );
}
