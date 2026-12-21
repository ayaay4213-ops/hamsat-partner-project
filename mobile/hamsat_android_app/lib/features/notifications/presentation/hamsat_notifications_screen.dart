import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatNotificationsScreen extends StatefulWidget {
  const HamsatNotificationsScreen({super.key});
  @override
  State<HamsatNotificationsScreen> createState() => _HamsatNotificationsScreenState();
}

class _HamsatNotificationsScreenState extends State<HamsatNotificationsScreen> {
  late Future<List<Map<String, dynamic>>> _items;
  RealtimeChannel? _channel;
  @override
  void initState() {
    super.initState();
    _items = _load();
    final userId = HamsatSupabase.client.auth.currentUser?.id;
    if (userId != null) {
      _channel = HamsatSupabase.client.channel('flutter-notifications-$userId')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'recipient_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..subscribe();
    }
  }

  @override
  void dispose() {
    final channel = _channel;
    if (channel != null) HamsatSupabase.client.removeChannel(channel);
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final userId = HamsatSupabase.client.auth.currentUser?.id;
    if (userId == null) return <Map<String, dynamic>>[];
    final rows = await HamsatSupabase.client.from('notifications')
      .select('id,type,title,body,actor_id,target_url,created_at,read_at')
      .eq('recipient_id', userId)
      .order('created_at', ascending: false).limit(60);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> _refresh() async {
    final next = _load(); setState(() => _items = next); await next;
  }

  Future<void> _markAllRead() async {
    try {
      final userId = HamsatSupabase.client.auth.currentUser?.id;
      if (userId == null) return;
      await HamsatSupabase.client.from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('recipient_id', userId)
        .isFilter('read_at', null);
      await _refresh();
    } catch (error) {
      if (mounted) _notice('تعذر تحديث الإشعارات: $error');
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['read_at'] != null) return;
    try {
      final userId = HamsatSupabase.client.auth.currentUser?.id;
      if (userId == null) return;
      await HamsatSupabase.client.from('notifications')
        .update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('recipient_id', userId)
        .eq('id', item['id']);
      await _refresh();
    } catch (error) {
      if (mounted) _notice('تعذر تحديث الإشعار: $error');
    }
  }

  void _notice(String value) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(value), backgroundColor: HamsatColors.surface));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('الإشعارات'),
      actions: [TextButton(onPressed: _markAllRead,
        child: const Text('قراءة الكل', style: TextStyle(color: HamsatColors.gold)))],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل الإشعارات\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final items = snapshot.data ?? [];
          if (items.isEmpty) return ListView(children: const [
            SizedBox(height: 130),
            Center(child: Text('لا توجد إشعارات حالياً',
              style: TextStyle(color: Colors.white60))),
          ]);
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              final unread = item['read_at'] == null;
              final title = (item['title'] ?? 'إشعار من همسات').toString();
              final body = (item['body'] ?? '').toString();
              final date = DateTime.tryParse(item['created_at']?.toString() ?? '');
              return Material(
                color: unread ? const Color(0xFF302416) : HamsatColors.surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _markRead(item),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(unread ? Icons.notifications_active_outlined : Icons.notifications_none_rounded,
                        color: HamsatColors.gold, size: 24),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                        if (body.isNotEmpty) Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Text(body, textDirection: TextDirection.rtl,
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ),
                        if (date != null) Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(date.toLocal().toString().substring(0, 16),
                            style: const TextStyle(color: Colors.white38, fontSize: 10)),
                        ),
                      ])),
                      if (unread) const Icon(Icons.circle, color: HamsatColors.gold, size: 8),
                    ]),
                  ),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
