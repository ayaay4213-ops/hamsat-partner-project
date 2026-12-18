import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatInboxScreen extends StatefulWidget {
  const HamsatInboxScreen({super.key});

  @override
  State<HamsatInboxScreen> createState() => _HamsatInboxScreenState();
}

class _HamsatInboxScreenState extends State<HamsatInboxScreen> {
  late Future<List<_Conversation>> _conversations;

  @override
  void initState() {
    super.initState();
    _conversations = _loadConversations();
  }

  Future<List<_Conversation>> _loadConversations() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final rows = List<Map<String, dynamic>>.from(
      await client.from('dm_conversations')
          .select('id,user_a,user_b,updated_at')
          .or('user_a.eq.${user.id},user_b.eq.${user.id}')
          .order('updated_at', ascending: false).limit(50),
    );
    if (rows.isEmpty) return [];
    final ids = rows.map((row) => row['id'].toString()).toList();
    final otherIds = rows.map((row) =>
      row['user_a'] == user.id ? row['user_b'].toString() : row['user_a'].toString()
    ).toSet().toList();
    final messages = List<Map<String, dynamic>>.from(
      await client.from('dm_messages')
          .select('id,conversation_id,sender_id,body,created_at,read_at')
          .inFilter('conversation_id', ids)
          .order('created_at', ascending: false).limit(500),
    );
    final people = List<Map<String, dynamic>>.from(
      await client.from('profiles')
          .select('id,display_name,handle,avatar_url,equipped_profile_frame_id')
          .inFilter('id', otherIds),
    );
    final frameIds = people
        .map((person) => person['equipped_profile_frame_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final frameRows = frameIds.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(await client.from('shop_items')
            .select('id,image_url')
            .eq('item_type', 'profile_frame')
            .inFilter('id', frameIds));
    final frameUrls = {
      for (final row in frameRows)
        row['id'].toString(): row['image_url']?.toString(),
    };
    final byId = {
      for (final person in people)
        person['id']: {
          ...person,
          'profile_frame_url': frameUrls[person['equipped_profile_frame_id']?.toString()],
        },
    };
    final latest = <String, Map<String, dynamic>>{};
    final unread = <String, int>{};
    for (final message in messages) {
      final conversationId = message['conversation_id'].toString();
      latest.putIfAbsent(conversationId, () => message);
      if (message['sender_id'] != user.id && message['read_at'] == null) {
        unread[conversationId] = (unread[conversationId] ?? 0) + 1;
      }
    }
    return rows.map((row) {
      final otherId = row['user_a'] == user.id
          ? row['user_b'].toString() : row['user_a'].toString();
      final person = byId[otherId] ?? <String, dynamic>{};
      final last = latest[row['id'].toString()];
      return _Conversation(
        id: row['id'].toString(),
        otherUserId: otherId,
        name: (person['display_name'] ?? person['handle'] ?? 'عضو همسات').toString(),
        handle: (person['handle'] ?? '').toString(),
        avatarUrl: person['avatar_url']?.toString(),
        frameUrl: person['profile_frame_url']?.toString(),
        preview: (last?['body'] ?? 'ابدئي المحادثة').toString(),
        unread: unread[row['id'].toString()] ?? 0,
        updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    final next = _loadConversations();
    setState(() => _conversations = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('الرسائل الخاصة'),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<List<_Conversation>>(
        future: _conversations,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 100),
              Center(child: Text('تعذر تحميل الرسائل\n${snapshot.error}',
                textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
            ]);
          }
          final items = snapshot.data ?? [];
          if (items.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 110),
              Icon(Icons.chat_bubble_outline_rounded, color: HamsatColors.gold, size: 42),
              SizedBox(height: 14),
              Center(child: Text('لا توجد محادثات بعد', style: TextStyle(color: Color(0xFFF4E7CC)))),
              SizedBox(height: 7),
              Center(child: Text('ابدئي محادثة من ملف أحد الأعضاء.', style: TextStyle(color: Colors.white54))),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length,
            separatorBuilder: (_, __) => Divider(color: HamsatColors.gold.withValues(alpha: .12)),
            itemBuilder: (context, index) {
              final item = items[index];
              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
                leading: SizedBox(
                  width: 58,
                  height: 58,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircleAvatar(
                        radius: 23,
                        backgroundColor: HamsatColors.scaffoldTop,
                        backgroundImage: item.avatarUrl != null ? NetworkImage(item.avatarUrl!) : null,
                        child: item.avatarUrl == null
                            ? const Icon(Icons.person_rounded, color: HamsatColors.gold) : null,
                      ),
                      if (item.frameUrl != null && item.frameUrl!.isNotEmpty)
                        Image.network(
                          item.frameUrl!,
                          width: 58,
                          height: 58,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                    ],
                  ),
                ),
                title: Text(item.name, style: const TextStyle(
                  color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700,
                )),
                subtitle: Text(item.preview, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white60)),
                trailing: item.unread > 0
                    ? CircleAvatar(radius: 11, backgroundColor: HamsatColors.gold,
                        child: Text('${item.unread}', style: const TextStyle(color: Colors.black, fontSize: 10)))
                    : const Icon(Icons.chevron_left_rounded, color: HamsatColors.gold),
                onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => HamsatConversationScreen(
                      conversationId: item.id,
                      title: item.name,
                      otherUserId: item.otherUserId,
                    ),
                  ));
                  if (mounted) await _refresh();
                },
              );
            },
          );
        },
      ),
    ),
  );
}

class HamsatConversationScreen extends StatefulWidget {
  const HamsatConversationScreen({
    super.key,
    required this.conversationId,
    required this.title,
    required this.otherUserId,
  });

  final String conversationId, title, otherUserId;

  @override
  State<HamsatConversationScreen> createState() => _HamsatConversationScreenState();
}

class _HamsatConversationScreenState extends State<HamsatConversationScreen> {
  final _message = TextEditingController();
  final _scroll = ScrollController();
  late Future<List<_DirectMessage>> _messages;
  bool _sending = false;
  RealtimeChannel? _messageChannel;

  @override
  void initState() {
    super.initState();
    _messages = _loadMessages();
    _messageChannel = HamsatSupabase.client.channel('flutter-dm-${widget.conversationId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'dm_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: widget.conversationId,
        ),
        callback: (_) {
          if (mounted) _refresh();
        },
      )
      ..subscribe();
  }

  @override
  void dispose() {
    final channel = _messageChannel;
    if (channel != null) HamsatSupabase.client.removeChannel(channel);
    _message.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<List<_DirectMessage>> _loadMessages() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('انتهت جلسة الدخول.');
    final rows = List<Map<String, dynamic>>.from(
      await client.from('dm_messages')
          .select('id,sender_id,body,created_at,read_at')
          .eq('conversation_id', widget.conversationId)
          .order('created_at', ascending: true).limit(200),
    );
    await client.from('dm_messages').update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', widget.conversationId)
        .neq('sender_id', user.id).isFilter('read_at', null);
    return rows.map((row) => _DirectMessage(
      id: row['id'].toString(),
      senderId: row['sender_id'].toString(),
      body: row['body'].toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
    )).toList();
  }

  Future<void> _refresh() async {
    final next = _loadMessages();
    setState(() => _messages = next);
    await next;
  }

  Future<void> _send() async {
    final body = _message.text.trim();
    if (body.isEmpty || _sending) return;
    if (body.length > 2000) {
      _notice('الرسالة طويلة جداً.');
      return;
    }
    setState(() => _sending = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      await HamsatSupabase.client.from('dm_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': user.id,
        'body': body,
      });
      _message.clear();
      await _refresh();
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الرسالة: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _notice(String value) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.background,
      foregroundColor: HamsatColors.gold,
      title: Text(widget.title),
    ),
    body: Column(children: [
      Expanded(
        child: RefreshIndicator(
          color: HamsatColors.gold,
          onRefresh: _refresh,
          child: FutureBuilder<List<_DirectMessage>>(
            future: _messages,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
              }
              if (snapshot.hasError) {
                return Center(child: Text('تعذر تحميل المحادثة: ${snapshot.error}',
                    style: const TextStyle(color: Colors.white70)));
              }
              final rows = snapshot.data ?? [];
              if (rows.isEmpty) {
                return ListView(children: const [
                  SizedBox(height: 120),
                  Center(child: Text('ابدئي المحادثة برسالة لطيفة.', style: TextStyle(color: Colors.white60))),
                ]);
              }
              return ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.all(14),
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final own = rows[index].senderId == HamsatSupabase.client.auth.currentUser?.id;
                  return Align(
                    alignment: own ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 300),
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                      decoration: BoxDecoration(
                        color: own ? const Color(0xFF5A4322) : HamsatColors.surface,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: HamsatColors.gold.withValues(alpha: .16)),
                      ),
                      child: Text(rows[index].body, textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Color(0xFFF4E7CC), height: 1.5)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
      SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _message,
                minLines: 1,
                maxLines: 4,
                textDirection: TextDirection.rtl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'اكتبي رسالتك...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  filled: true,
                  fillColor: HamsatColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send_rounded),
              style: IconButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: Colors.black),
            ),
          ]),
        ),
      ),
    ]),
  );
}

class _Conversation {
  const _Conversation({
    required this.id, required this.otherUserId, required this.name,
    required this.handle, required this.avatarUrl, required this.frameUrl, required this.preview,
    required this.unread, required this.updatedAt,
  });
  final String id, otherUserId, name, handle, preview;
  final String? avatarUrl, frameUrl;
  final int unread;
  final DateTime updatedAt;
}

class _DirectMessage {
  const _DirectMessage({required this.id, required this.senderId, required this.body, required this.createdAt});
  final String id, senderId, body;
  final DateTime createdAt;
}
