import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = true;
  String? _error;
  RealtimeChannel? _inboxChannel;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _inboxChannel = _client.channel('flutter-inbox')
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'dm_messages', callback: (_) => _load())
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'dm_conversations', callback: (_) => _load())
      ..subscribe();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => _load());
    _load();
  }

  @override
  void dispose() {
    _poll?.cancel();
    final channel = _inboxChannel;
    if (channel != null) _client.removeChannel(channel);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final rows = await _client.from('dm_conversations')
        .select('id,user_a,user_b,updated_at')
        .or('user_a.eq.${user.id},user_b.eq.${user.id}')
        .order('updated_at', ascending: false).limit(50);
      final otherIds = rows.map((row) => row['user_a'] == user.id ? row['user_b'].toString() : row['user_a'].toString()).toSet().toList();
      final profiles = otherIds.isEmpty ? <Map<String, dynamic>>[] :
        await _client.from('profiles').select('id,handle,display_name,avatar_url').inFilter('id', otherIds);
      final byId = {for (final p in profiles) p['id'].toString(): p};
      final conversationIds = rows.map((row) => row['id']).toList();
      final unreadRows = conversationIds.isEmpty ? <Map<String, dynamic>>[] :
        (await _client.from('dm_messages').select('conversation_id')
          .inFilter('conversation_id', conversationIds).neq('sender_id', user.id).isFilter('read_at', null)).cast<Map<String, dynamic>>();
      final unreadCounts = <String, int>{};
      for (final row in unreadRows) {
        final id = row['conversation_id'].toString();
        unreadCounts[id] = (unreadCounts[id] ?? 0) + 1;
      }
      final mapped = <Map<String, dynamic>>[];
      for (final row in rows) {
        final otherId = row['user_a'] == user.id ? row['user_b'].toString() : row['user_a'].toString();
        final last = await _client.from('dm_messages').select('body,message_type,created_at')
          .eq('conversation_id', row['id']).order('created_at', ascending: false).limit(1).maybeSingle();
        final preview = last?['message_type'] == 'image' ? '📷 صورة' :
          last?['message_type'] == 'voice' ? '🎙️ رسالة صوتية' : last?['body'] ?? '';
        mapped.add({...row, 'other': byId[otherId] ?? {'id': otherId, 'display_name': 'عضو'},
          'last_message': preview, 'unread': unreadCounts[row['id'].toString()] ?? 0});
      }
      if (mounted) setState(() { _conversations = mapped; _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الرسائل')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
      : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('إعادة المحاولة'))]))
      : RefreshIndicator(onRefresh: _load, child: _conversations.isEmpty
        ? ListView(children: const [SizedBox(height: 180), Center(child: Text('لا توجد محادثات بعد.'))])
        : ListView.separated(
          itemCount: _conversations.length,
          separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
          itemBuilder: (context, index) {
            final row = _conversations[index];
            final other = row['other'] as Map<String, dynamic>;
            final avatar = other['avatar_url']?.toString();
            return ListTile(
              leading: CircleAvatar(backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar == null || avatar.isEmpty ? const Icon(Icons.person) : null),
              title: Text(other['display_name']?.toString() ?? 'عضو'),
              subtitle: Text(row['last_message']?.toString() ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: (row['unread'] as int? ?? 0) > 0
                ? CircleAvatar(radius: 12, backgroundColor: HamsatApp.gold,
                    child: Text(row['unread'].toString(), style: const TextStyle(color: Colors.black, fontSize: 10, fontWeight: FontWeight.bold)))
                : null,
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => DirectChatScreen(conversationId: row['id'].toString(), otherName: other['display_name']?.toString() ?? 'عضو')));
                _load();
              },
            );
          },
        )),
    floatingActionButton: FloatingActionButton(
      backgroundColor: HamsatApp.gold,
      foregroundColor: Colors.black,
      onPressed: () async {
        final handle = TextEditingController();
        final value = await showDialog<String>(context: context, builder: (context) => AlertDialog(
          title: const Text('بدء محادثة'),
          content: TextField(controller: handle, decoration: const InputDecoration(labelText: 'اسم المستخدم أو HAMSAT ID'), textDirection: TextDirection.ltr),
          actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')), FilledButton(onPressed: () => Navigator.pop(context, handle.text.trim()), child: const Text('متابعة'))],
        ));
        final target = (value ?? '').trim();
        handle.dispose();
        if (target.isEmpty) return;
        try {
          final isId = RegExp(r'^(?:HAMSAT-?)?\d+$', caseSensitive: false).hasMatch(target);
          final idText = target.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '');
          final query = _client.from('profiles').select('id,display_name');
          final profile = isId ? await query.eq('public_id', int.parse(idText)).maybeSingle() : await query.eq('handle', target.toLowerCase()).maybeSingle();
          if (profile == null) throw const AuthException('لم نعثر على هذا العضو.');
          final conversationId = await _client.rpc('get_or_create_conversation', params: {'p_other_user': profile['id']});
          if (!mounted) return;
          await Navigator.push(context, MaterialPageRoute(builder: (_) => DirectChatScreen(conversationId: conversationId.toString(), otherName: profile['display_name']?.toString() ?? 'عضو')));
          _load();
        } catch (error) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      },
      child: const Icon(Icons.edit),
    ),
  );
}

class DirectChatScreen extends StatefulWidget {
  const DirectChatScreen({super.key, required this.conversationId, required this.otherName});
  final String conversationId;
  final String otherName;
  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  final _client = HamsatSupabase.client;
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  RealtimeChannel? _channel;
  bool _sending = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    _channel = _client.channel('flutter-dm-${widget.conversationId}')
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'dm_messages',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'conversation_id', value: widget.conversationId),
        callback: (_) => _load())
      ..subscribe();
  }

  Future<void> _load() async {
    try {
      final rows = await _client.from('dm_messages').select('id,sender_id,body,created_at,deleted_for')
        .eq('conversation_id', widget.conversationId).order('created_at').limit(200);
      final userId = _client.auth.currentUser?.id;
      final visible = rows.where((m) => !((m['deleted_for'] as List?)?.contains(userId) ?? false)).toList();
      if (mounted) setState(() { _messages = visible.cast<Map<String, dynamic>>(); _loading = false; });
      await _client.from('dm_messages').update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', widget.conversationId).neq('sender_id', userId ?? '').isFilter('read_at', null);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty || _sending || body.length > 2000) return;
    setState(() => _sending = true);
    try {
      await _client.from('dm_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': _client.auth.currentUser?.id,
        'body': body,
      });
      _controller.clear();
      await _load();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    final channel = _channel;
    if (channel != null) _client.removeChannel(channel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.otherName)),
    body: Column(children: [
      Expanded(child: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _messages.length,
          itemBuilder: (context, index) {
            final m = _messages[index];
            final mine = m['sender_id'] == _client.auth.currentUser?.id;
            return Align(
              alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
              child: Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 13),
                constraints: const BoxConstraints(maxWidth: 300),
                decoration: BoxDecoration(color: mine ? const Color(0xFF285B53) : HamsatApp.surface, borderRadius: BorderRadius.circular(14)),
                child: Text(m['body']?.toString() ?? ''),
              ),
            );
          },
        )),
      SafeArea(child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(children: [
          Expanded(child: TextField(controller: _controller, maxLength: 2000, decoration: const InputDecoration(counterText: '', hintText: 'اكتبي رسالة'))),
          IconButton.filled(onPressed: _sending ? null : _send, icon: const Icon(Icons.send)),
        ]),
      )),
    ]),
  );
}
