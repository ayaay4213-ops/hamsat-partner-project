import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';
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
          .select('id,conversation_id,sender_id,body,message_type,created_at,read_at')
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
        preview: _messagePreview(last),
        unread: unread[row['id'].toString()] ?? 0,
        updatedAt: DateTime.tryParse(row['updated_at']?.toString() ?? '') ?? DateTime.now(),
      );
    }).toList();
  }

  String _messagePreview(Map<String, dynamic>? row) {
    if (row == null) return 'ابدئي المحادثة';
    final body = (row['body'] ?? '').toString();
    if (body.isNotEmpty) return body;
    return switch ((row['message_type'] ?? 'text').toString()) {
      'image' => '📷 صورة',
      'voice' => '🎤 رسالة صوتية',
      'video' => '🎬 فيديو',
      _ => 'رسالة جديدة',
    };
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
  final _imagePicker = ImagePicker();
  final _recorder = AudioRecorder();
  DateTime? _recordStartedAt;
  bool _recording = false;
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
    _recorder.dispose();
    super.dispose();
  }

  Future<List<_DirectMessage>> _loadMessages() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('انتهت جلسة الدخول.');
    final rows = List<Map<String, dynamic>>.from(
      await client.from('dm_messages')
          .select('id,sender_id,body,message_type,media_path,media_type,media_size,voice_duration_ms,is_deleted,deleted_for,created_at,read_at')
          .eq('conversation_id', widget.conversationId)
          .order('created_at', ascending: true).limit(200),
    );
    await client.from('dm_messages').update({'read_at': DateTime.now().toUtc().toIso8601String()})
        .eq('conversation_id', widget.conversationId)
        .neq('sender_id', user.id).isFilter('read_at', null);
    final visibleRows = rows.where((row) {
      final deletedFor = List<String>.from(row['deleted_for'] ?? const []);
      return !deletedFor.contains(user.id);
    }).toList();
    final result = <_DirectMessage>[];
    for (final row in visibleRows) {
      String? mediaUrl;
      final mediaPath = row['media_path']?.toString();
      if (mediaPath != null && mediaPath.isNotEmpty && row['is_deleted'] != true) {
        try {
          mediaUrl = await client.storage.from('hamsat-private-dm').createSignedUrl(mediaPath, 3600);
        } catch (_) {}
      }
      result.add(_DirectMessage(
        id: row['id'].toString(),
        senderId: row['sender_id'].toString(),
        body: row['body'].toString(),
        messageType: (row['message_type'] ?? 'text').toString(),
        mediaUrl: mediaUrl,
        isDeleted: row['is_deleted'] == true,
        voiceDurationMs: (row['voice_duration_ms'] as num?)?.toInt(),
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
      ));
    }
    return result;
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
        'message_type': 'text',
      });
      _message.clear();
      await _refresh();
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الرسالة: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }


  Future<void> _pickAndSendImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery, imageQuality: 85, maxWidth: 1600,
      );
      if (image == null || !mounted) return;
      final size = await image.length();
      if (size <= 0 || size > 25 * 1024 * 1024) {
        _notice('حجم الصورة يجب ألا يتجاوز 25 ميغابايت.');
        return;
      }
      final extension = image.path.split('.').last.toLowerCase();
      final mimeType = image.mimeType ?? switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
      if (!['image/jpeg', 'image/png', 'image/webp'].contains(mimeType)) {
        _notice('صيغة الصورة غير مدعومة.');
        return;
      }
      await _sendPrivateMedia(
        file: File(image.path),
        extension: extension,
        mimeType: mimeType,
        messageType: 'image',
        size: size,
      );
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الصورة: $error');
    }
  }

  Future<void> _startRecording() async {
    try {
      final permitted = await _recorder.hasPermission();
      if (!permitted) {
        _notice('يجب السماح باستخدام المايك لتسجيل الرسالة الصوتية.');
        return;
      }
      final path = '${Directory.systemTemp.path}/hamsat_voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100),
        path: path,
      );
      if (mounted) setState(() {
        _recording = true;
        _recordStartedAt = DateTime.now();
      });
    } catch (error) {
      if (mounted) _notice('تعذر بدء التسجيل: $error');
    }
  }

  Future<void> _stopAndSendVoice() async {
    if (!_recording || _sending) return;
    final started = _recordStartedAt;
    setState(() { _recording = false; _sending = true; });
    try {
      final path = await _recorder.stop();
      final duration = started == null ? 0 : DateTime.now().difference(started).inMilliseconds;
      _recordStartedAt = null;
      if (path == null || !await File(path).exists()) throw Exception('لم يتم حفظ التسجيل.');
      if (duration < 700) throw Exception('التسجيل قصير جداً.');
      final file = File(path);
      final size = await file.length();
      if (size <= 0 || size > 25 * 1024 * 1024) throw Exception('حجم التسجيل غير صالح.');
      await _sendPrivateMedia(
        file: file,
        extension: 'm4a',
        mimeType: 'audio/mp4',
        messageType: 'voice',
        size: size,
        voiceDurationMs: duration,
      );
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الرسالة الصوتية: $error');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendPrivateMedia({
    required File file,
    required String extension,
    required String mimeType,
    required String messageType,
    required int size,
    int? voiceDurationMs,
  }) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      final storagePath = '${user.id}/${widget.conversationId}/${DateTime.now().microsecondsSinceEpoch}.$extension';
      await HamsatSupabase.client.storage.from('hamsat-private-dm').upload(
        storagePath, file,
        fileOptions: FileOptions(contentType: mimeType, upsert: false),
      );
      await HamsatSupabase.client.from('dm_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': user.id,
        'body': '',
        'message_type': messageType,
        'media_path': storagePath,
        'media_type': mimeType,
        'media_size': size,
        if (voiceDurationMs != null) 'voice_duration_ms': voiceDurationMs,
      });
      await _refresh();
    } catch (error) {
      if (mounted) _notice('تعذر رفع المرفق: $error');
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
                      child: rows[index].isDeleted
                        ? const Text('تم حذف هذه الرسالة', style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (rows[index].messageType == 'image' && rows[index].mediaUrl != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(rows[index].mediaUrl!, width: 230,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Text('تعذر عرض الصورة', style: TextStyle(color: Colors.white70))),
                                ),
                              if (rows[index].messageType == 'voice' && rows[index].mediaUrl != null)
                                _VoiceMessagePlayer(url: rows[index].mediaUrl!, durationMs: rows[index].voiceDurationMs ?? 0),
                              if (rows[index].body.isNotEmpty)
                                Text(rows[index].body, textDirection: TextDirection.rtl,
                                  style: const TextStyle(color: Color(0xFFF4E7CC), height: 1.5)),
                            ],
                          ),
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
            IconButton(
              tooltip: 'إرفاق صورة',
              onPressed: _sending || _recording ? null : _pickAndSendImage,
              icon: const Icon(Icons.image_outlined, color: HamsatColors.gold),
            ),
            IconButton(
              tooltip: _recording ? 'إيقاف التسجيل وإرساله' : 'تسجيل رسالة صوتية',
              onPressed: _sending ? null : (_recording ? _stopAndSendVoice : _startRecording),
              icon: Icon(_recording ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                color: _recording ? Colors.redAccent : HamsatColors.gold),
            ),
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
  const _DirectMessage({
    required this.id, required this.senderId, required this.body,
    required this.messageType, required this.mediaUrl, required this.isDeleted,
    required this.voiceDurationMs, required this.createdAt,
  });
  final String id, senderId, body, messageType;
  final String? mediaUrl;
  final bool isDeleted;
  final int? voiceDurationMs;
  final DateTime createdAt;
}

class _VoiceMessagePlayer extends StatefulWidget {
  const _VoiceMessagePlayer({required this.url, required this.durationMs});
  final String url;
  final int durationMs;

  @override
  State<_VoiceMessagePlayer> createState() => _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<_VoiceMessagePlayer> {
  final AudioPlayer _player = AudioPlayer();
  bool _loading = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_loading) return;
    try {
      if (_player.playing) {
        await _player.pause();
      } else {
        setState(() => _loading = true);
        if (_player.processingState == ProcessingState.idle) {
          await _player.setUrl(widget.url);
        }
        if (_player.processingState == ProcessingState.completed) {
          await _player.seek(Duration.zero);
        }
        if (mounted) setState(() => _loading = false);
        await _player.play();
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تشغيل الرسالة الصوتية.')),
        );
      }
    }
  }

  String _durationLabel(int ms) {
    final seconds = (ms / 1000).round();
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 190,
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        visualDensity: VisualDensity.compact,
        onPressed: _toggle,
        icon: _loading
          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: HamsatColors.gold))
          : Icon(_player.playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
              color: HamsatColors.gold, size: 32),
      ),
      Expanded(child: StreamBuilder<Duration>(
        stream: _player.positionStream,
        builder: (context, snapshot) {
          final position = snapshot.data ?? Duration.zero;
          final total = Duration(milliseconds: widget.durationMs);
          final progress = total.inMilliseconds <= 0 ? 0.0 :
            (position.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
          return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            LinearProgressIndicator(value: progress, minHeight: 3,
              backgroundColor: Colors.white24, color: HamsatColors.gold),
            const SizedBox(height: 5),
            Text(_durationLabel(widget.durationMs),
              style: const TextStyle(color: Colors.white70, fontSize: 10)),
          ]);
        },
      )),
    ]),
  );
}
