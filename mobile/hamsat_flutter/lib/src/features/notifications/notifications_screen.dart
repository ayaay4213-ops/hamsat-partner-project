import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
import '../../services/hamsat_supabase.dart';
import '../moments/moments_screen.dart';
import '../messages/inbox_screen.dart';
import '../people/people_screen.dart';
import '../rooms/room_screen.dart';
import '../wallet/store_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;
  RealtimeChannel? _channel;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    final userId = _client.auth.currentUser?.id;
    if (userId != null) {
      _channel = _client.channel('flutter-notifications-' + userId)
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'recipient_id',
            value: userId,
          ),
          callback: (_) => _load(),
        )
        ..subscribe();
    }
    _poll = Timer.periodic(const Duration(seconds: 20), (_) => _load());
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    final channel = _channel;
    if (channel != null) _client.removeChannel(channel);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('AUTH_REQUIRED');
      final rows = await _client
          .from('notifications')
          .select('id,type,title,body,actor_id,target_url,created_at,read_at')
          .eq('recipient_id', userId)
          .order('created_at', ascending: false)
          .limit(60);
      if (mounted)
        setState(() {
          _items = rows.cast<Map<String, dynamic>>();
          _loading = false;
          _error = null;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['read_at'] != null) return;
    try {
      await _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('id', item['id'])
          .eq('recipient_id', _client.auth.currentUser?.id ?? '');
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _openNotification(Map<String, dynamic> item) async {
    await _markRead(item);
    if (!mounted) return;
    final raw = item['target_url']?.toString() ?? '';
    final target = raw.startsWith('#') ? raw.substring(1) : raw;
    if (target.isEmpty || target == '/home') {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    if (target.startsWith('/moments')) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MomentsScreen()),
      );
    } else if (target.startsWith('/messages')) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const InboxScreen()),
      );
    } else if (target.startsWith('/friends') || target.startsWith('/people')) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PeopleScreen()),
      );
    } else if (target.startsWith('/wallet') || target.startsWith('/store')) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const StoreScreen()),
      );
    } else if (target.startsWith('/room/')) {
      final roomRef = target.substring('/room/'.length).split('/').first;
      try {
        final numeric = int.tryParse(
          roomRef.replaceFirst(RegExp(r'^ROOM-?'), ''),
        );
        final query = _client.from('rooms').select('id,title');
        final room = numeric == null
            ? await query.eq('id', roomRef).maybeSingle()
            : await query.eq('public_id', numeric).maybeSingle();
        if (room != null && mounted) {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RoomScreen(
                roomId: room['id'].toString(),
                roomTitle:
                    room['title']?.toString() ??
                    AppLocalizations.of(context)!.roomNotificationFallback,
              ),
            ),
          );
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.roomNotificationNotFound,
              ),
            ),
          );
        }
      } catch (error) {
        if (mounted)
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.notificationRead)),
      );
    }
  }

  Future<void> _markAll() async {
    try {
      await _client
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('recipient_id', _client.auth.currentUser?.id ?? '')
          .isFilter('read_at', null);
      await _load();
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
      title: Text(AppLocalizations.of(context)!.notificationsTitle),
      actions: [
        TextButton(
          onPressed: _items.any((x) => x['read_at'] == null) ? _markAll : null,
          child: Text(AppLocalizations.of(context)!.markAllRead),
        ),
      ],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _error == 'Exception: AUTH_REQUIRED'
                      ? AppLocalizations.of(context)!.loginRequired
                      : _error!,
                ),
                TextButton(
                  onPressed: _load,
                  child: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _items.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 180),
                      Center(
                        child: Text(
                          AppLocalizations.of(context)!.noNotifications,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final item = _items[index];
                      final unread = item['read_at'] == null;
                      return ListTile(
                        tileColor: unread ? HamsatApp.surface : null,
                        leading: CircleAvatar(
                          backgroundColor: HamsatApp.teal.withValues(
                            alpha: .18,
                          ),
                          child: Icon(
                            _icon(item['type']?.toString()),
                            color: HamsatApp.gold,
                          ),
                        ),
                        title: Text(
                          item['title']?.toString() ?? 'إشعار همسات',
                          style: TextStyle(
                            fontWeight: unread
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(
                          item['body']?.toString() ?? '',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: unread
                            ? const Icon(
                                Icons.circle,
                                size: 9,
                                color: HamsatApp.gold,
                              )
                            : null,
                        onTap: () => _openNotification(item),
                      );
                    },
                  ),
          ),
  );

  IconData _icon(String? type) => switch (type) {
    'gift' => Icons.card_giftcard,
    'message' => Icons.chat_bubble_outline,
    'follow' => Icons.person_add_alt,
    'room' => Icons.graphic_eq,
    _ => Icons.notifications_none,
  };
}
