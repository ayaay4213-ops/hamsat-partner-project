import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
import '../../services/hamsat_supabase.dart';
import '../../services/hamsat_livekit_audio.dart';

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
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'dm_messages',
        callback: (_) => _load(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'dm_conversations',
        callback: (_) => _load(),
      )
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
      final rows = await _client
          .from('dm_conversations')
          .select('id,user_a,user_b,updated_at')
          .or('user_a.eq.${user.id},user_b.eq.${user.id}')
          .order('updated_at', ascending: false)
          .limit(50);
      final otherIds = rows
          .map(
            (row) => row['user_a'] == user.id
                ? row['user_b'].toString()
                : row['user_a'].toString(),
          )
          .toSet()
          .toList();
      final profiles = otherIds.isEmpty
          ? <Map<String, dynamic>>[]
          : await _client
                .from('profiles')
                .select('id,handle,display_name,avatar_url')
                .inFilter('id', otherIds);
      final byId = {for (final p in profiles) p['id'].toString(): p};
      final conversationIds = rows.map((row) => row['id']).toList();
      final unreadRows = conversationIds.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('dm_messages')
                    .select('conversation_id')
                    .inFilter('conversation_id', conversationIds)
                    .neq('sender_id', user.id)
                    .isFilter('read_at', null))
                .cast<Map<String, dynamic>>();
      final unreadCounts = <String, int>{};
      for (final row in unreadRows) {
        final id = row['conversation_id'].toString();
        unreadCounts[id] = (unreadCounts[id] ?? 0) + 1;
      }
      final l10n = AppLocalizations.of(context)!;
      final mapped = <Map<String, dynamic>>[];
      for (final row in rows) {
        final otherId = row['user_a'] == user.id
            ? row['user_b'].toString()
            : row['user_a'].toString();
        final last = await _client
            .from('dm_messages')
            .select('body,message_type,created_at')
            .eq('conversation_id', row['id'])
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        final preview = last?['message_type'] == 'image'
            ? l10n.imageMessagePreview
            : last?['message_type'] == 'voice'
            ? l10n.voiceMessagePreview
            : last?['body'] ?? '';
        mapped.add({
          ...row,
          'other': byId[otherId] ?? {'id': otherId, 'display_name': null},
          'last_message': preview,
          'unread': unreadCounts[row['id'].toString()] ?? 0,
        });
      }
      if (mounted)
        setState(() {
          _conversations = mapped;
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

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context)!.messagesTitle)),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                TextButton(
                  onPressed: _load,
                  child: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _conversations.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 180),
                      Center(
                        child: Text(
                          AppLocalizations.of(context)!.noConversations,
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    itemCount: _conversations.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) {
                      final row = _conversations[index];
                      final other = row['other'] as Map<String, dynamic>;
                      final avatar = other['avatar_url']?.toString();
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: avatar != null && avatar.isNotEmpty
                              ? NetworkImage(avatar)
                              : null,
                          child: avatar == null || avatar.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(
                          other['display_name']?.toString() ??
                              AppLocalizations.of(context)!.defaultMember,
                        ),
                        subtitle: Text(
                          row['last_message']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: (row['unread'] as int? ?? 0) > 0
                            ? CircleAvatar(
                                radius: 12,
                                backgroundColor: HamsatApp.gold,
                                child: Text(
                                  row['unread'].toString(),
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : null,
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DirectChatScreen(
                                conversationId: row['id'].toString(),
                                otherName:
                                    other['display_name']?.toString() ??
                                    AppLocalizations.of(context)!.defaultMember,
                                otherUserId: other['id']?.toString(),
                              ),
                            ),
                          );
                          _load();
                        },
                      );
                    },
                  ),
          ),
    floatingActionButton: FloatingActionButton(
      backgroundColor: HamsatApp.gold,
      foregroundColor: Colors.black,
      onPressed: () async {
        final handle = TextEditingController();
        final value = await showDialog<String>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(AppLocalizations.of(context)!.startConversation),
            content: TextField(
              controller: handle,
              decoration: InputDecoration(
                labelText: AppLocalizations.of(context)!.usernameOrHamsatId,
              ),
              textDirection: TextDirection.ltr,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, handle.text.trim()),
                child: Text(AppLocalizations.of(context)!.continueAction),
              ),
            ],
          ),
        );
        final target = (value ?? '').trim();
        handle.dispose();
        if (target.isEmpty) return;
        try {
          final isId = RegExp(
            r'^(?:HAMSAT-?)?\d+$',
            caseSensitive: false,
          ).hasMatch(target);
          final idText = target.toUpperCase().replaceFirst(
            RegExp(r'^HAMSAT-?'),
            '',
          );
          final query = _client.from('profiles').select('id,display_name');
          final profile = isId
              ? await query.eq('public_id', int.parse(idText)).maybeSingle()
              : await query.eq('handle', target.toLowerCase()).maybeSingle();
          if (profile == null)
            throw const AuthException('لم نعثر على هذا العضو.');
          final conversationId = await _client.rpc(
            'get_or_create_conversation',
            params: {'p_other_user': profile['id']},
          );
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DirectChatScreen(
                conversationId: conversationId.toString(),
                otherName: profile['display_name']?.toString() ?? 'عضو',
                otherUserId: profile['id']?.toString(),
              ),
            ),
          );
          _load();
        } catch (error) {
          if (mounted)
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(error.toString())));
        }
      },
      child: const Icon(Icons.edit),
    ),
  );
}

class DirectChatScreen extends StatefulWidget {
  const DirectChatScreen({
    super.key,
    required this.conversationId,
    required this.otherName,
    this.otherUserId,
  });
  final String conversationId;
  final String otherName;
  final String? otherUserId;
  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  final _picker = ImagePicker();
  XFile? _selectedImage;
  PlatformFile? _selectedVoice;
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  DateTime? _recordingStartedAt;
  final _client = HamsatSupabase.client;
  final _controller = TextEditingController();
  List<Map<String, dynamic>> _messages = [];
  RealtimeChannel? _channel;
  bool _sending = false;
  bool _loading = true;
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    _loadBlockState();
    _load();
    _channel = _client.channel('flutter-dm-${widget.conversationId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'dm_messages',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'conversation_id',
          value: widget.conversationId,
        ),
        callback: (_) => _load(),
      )
      ..subscribe();
  }

  Future<void> _load() async {
    try {
      final rows = await _client
          .from('dm_messages')
          .select('*')
          .eq('conversation_id', widget.conversationId)
          .order('created_at')
          .limit(200);
      final userId = _client.auth.currentUser?.id;
      final visible = rows
          .where(
            (m) => !((m['deleted_for'] as List?)?.contains(userId) ?? false),
          )
          .toList();
      final hydrated = <Map<String, dynamic>>[];
      for (final raw in visible) {
        final message = Map<String, dynamic>.from(raw);
        if (message['media_path'] != null && message['is_deleted'] != true) {
          try {
            message['media_url'] = await _client.storage
                .from('hamsat-private-dm')
                .createSignedUrl(message['media_path'].toString(), 3600);
          } catch (_) {}
        }
        hydrated.add(message);
      }
      if (mounted)
        setState(() {
          _messages = hydrated;
          _loading = false;
        });
      final privacy = await _client
          .from('dm_privacy_settings')
          .select('read_receipts')
          .eq('user_id', userId ?? '')
          .maybeSingle();
      if (privacy?['read_receipts'] != false) {
        await _client
            .from('dm_messages')
            .update({'read_at': DateTime.now().toUtc().toIso8601String()})
            .eq('conversation_id', widget.conversationId)
            .neq('sender_id', userId ?? '')
            .isFilter('read_at', null);
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _loadBlockState() async {
    final me = _client.auth.currentUser?.id;
    final other = widget.otherUserId;
    if (me == null || other == null || other.isEmpty) return;
    try {
      final row = await _client
          .from('user_blocks')
          .select('blocked_id')
          .eq('blocker_id', me)
          .eq('blocked_id', other)
          .maybeSingle();
      if (mounted) setState(() => _blocked = row != null);
    } catch (_) {}
  }

  Future<void> _toggleBlock() async {
    final other = widget.otherUserId;
    if (other == null || other.isEmpty) return;
    try {
      final profile = await _client
          .from('profiles')
          .select('public_id')
          .eq('id', other)
          .maybeSingle();
      final publicId = profile?['public_id'];
      if (publicId == null)
        throw const AuthException('تعذر العثور على معرف العضو.');
      final wasBlocked = _blocked;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            wasBlocked
                ? AppLocalizations.of(context)!.unblockMemberTitle
                : AppLocalizations.of(context)!.blockMemberTitle,
          ),
          content: Text(
            wasBlocked
                ? AppLocalizations.of(context)!.unblockDescription
                : AppLocalizations.of(context)!.blockDescription,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                wasBlocked
                    ? AppLocalizations.of(context)!.unblockMemberAction
                    : AppLocalizations.of(context)!.blockMemberAction,
              ),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      if (wasBlocked) {
        await _client.rpc(
          'unblock_user',
          params: {'p_target_public_id': publicId},
        );
      } else {
        await _client.rpc(
          'block_user',
          params: {'p_target_public_id': publicId},
        );
      }
      if (mounted) {
        setState(() => _blocked = !wasBlocked);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              !wasBlocked
                  ? AppLocalizations.of(context)!.memberBlocked
                  : AppLocalizations.of(context)!.memberUnblocked,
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
  }

  Future<void> _privacySettings() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    try {
      final current = await _client
          .from('dm_privacy_settings')
          .select('*')
          .eq('user_id', userId)
          .maybeSingle();
      var who = current?['who_can_message']?.toString() ?? 'everyone';
      var online = current?['show_online'] != false;
      var receipts = current?['read_receipts'] != false;
      final saved = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialog) => StatefulBuilder(
          builder: (context, refresh) => AlertDialog(
            title: Text(AppLocalizations.of(context)!.dmPrivacyTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: who,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.whoCanMessage,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'everyone',
                      child: Text(AppLocalizations.of(context)!.everyone),
                    ),
                    DropdownMenuItem(
                      value: 'friends',
                      child: Text(AppLocalizations.of(context)!.friendsOnly),
                    ),
                    DropdownMenuItem(
                      value: 'nobody',
                      child: Text(AppLocalizations.of(context)!.nobody),
                    ),
                  ],
                  onChanged: (v) => refresh(() => who = v ?? who),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(AppLocalizations.of(context)!.showOnlineStatus),
                  value: online,
                  onChanged: (v) => refresh(() => online = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(AppLocalizations.of(context)!.readReceipts),
                  value: receipts,
                  onChanged: (v) => refresh(() => receipts = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(AppLocalizations.of(context)!.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, {
                  'who': who,
                  'online': online,
                  'receipts': receipts,
                }),
                child: Text(AppLocalizations.of(context)!.save),
              ),
            ],
          ),
        ),
      );
      if (saved == null) return;
      await _client.from('dm_privacy_settings').upsert({
        'user_id': userId,
        'who_can_message': saved['who'],
        'show_online': saved['online'],
        'read_receipts': saved['receipts'],
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.privacySaved)),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _messageOptions(Map<String, dynamic> message) async {
    final mine = message['sender_id'] == _client.auth.currentUser?.id;
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(AppLocalizations.of(context)!.deleteForMe),
              onTap: () => Navigator.pop(context, 'delete_me'),
            ),
            if (mine)
              ListTile(
                leading: const Icon(
                  Icons.delete_forever,
                  color: Colors.redAccent,
                ),
                title: Text(AppLocalizations.of(context)!.deleteForBoth),
                onTap: () => Navigator.pop(context, 'delete_all'),
              ),
            if (!mine)
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(AppLocalizations.of(context)!.reportMessage),
                onTap: () => Navigator.pop(context, 'report'),
              ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    try {
      if (choice == 'delete_me' || choice == 'delete_all') {
        await _client.rpc(
          'hamsat_delete_dm_message',
          params: {
            'p_message_id': message['id'],
            'p_scope': choice == 'delete_all' ? 'all' : 'me',
          },
        );
      } else if (choice == 'report') {
        final details = TextEditingController();
        var reason = 'other';
        final data = await showDialog<Map<String, String>>(
          context: context,
          builder: (dialog) => StatefulBuilder(
            builder: (context, refresh) => AlertDialog(
              title: Text(AppLocalizations.of(context)!.reportMessageTitle),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: reason,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(context)!.reason,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'spam',
                        child: Text(AppLocalizations.of(context)!.spamOrFraud),
                      ),
                      DropdownMenuItem(
                        value: 'harassment',
                        child: Text(
                          AppLocalizations.of(context)!.abuseOrHarassment,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'inappropriate',
                        child: Text(
                          AppLocalizations.of(context)!.inappropriateContent,
                        ),
                      ),
                      DropdownMenuItem(
                        value: 'other',
                        child: Text(AppLocalizations.of(context)!.otherReason),
                      ),
                    ],
                    onChanged: (v) => refresh(() => reason = v ?? reason),
                  ),
                  TextField(
                    controller: details,
                    maxLength: 1000,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: AppLocalizations.of(
                        context,
                      )!.additionalDetails,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, {
                    'reason': reason,
                    'details': details.text.trim(),
                  }),
                  child: Text(AppLocalizations.of(context)!.sendReport),
                ),
              ],
            ),
          ),
        );
        final detailsText = details.text.trim();
        details.dispose();
        if (data == null) return;
        await _client.from('dm_message_reports').insert({
          'message_id': message['id'],
          'reporter_id': _client.auth.currentUser?.id,
          'reported_user_id': message['sender_id'],
          'reason': data['reason'],
          'details': data['details'] ?? detailsText,
        });
      }
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 1920,
      );
      if (image == null) return;
      if (await image.length() > 5 * 1024 * 1024) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.imageTooLarge),
            ),
          );
        return;
      }
      if (mounted)
        setState(() {
          _selectedImage = image;
          _selectedVoice = null;
        });
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _startVoiceRecording() async {
    if (_recording || _sending) return;
    if (HamsatLiveKitAudio.hasActiveRoom) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.closeRoomBeforeVoiceRecord,
            ),
          ),
        );
      return;
    }
    try {
      if (!await _recorder.hasPermission())
        throw AuthException(
          AppLocalizations.of(context)!.microphonePermissionRequired,
        );
      final path =
          Directory.systemTemp.path +
          '/hamsat_voice_' +
          DateTime.now().microsecondsSinceEpoch.toString() +
          '.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 64000,
          sampleRate: 24000,
          numChannels: 1,
          autoGain: true,
          echoCancel: true,
          noiseSuppress: true,
        ),
        path: path,
      );
      if (mounted)
        setState(() {
          _recording = true;
          _recordingStartedAt = DateTime.now();
        });
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _cancelVoiceRecording() async {
    try {
      await _recorder.cancel();
    } catch (_) {}
    if (mounted)
      setState(() {
        _recording = false;
        _recordingStartedAt = null;
      });
  }

  Future<void> _finishVoiceRecording() async {
    if (!_recording || _sending) return;
    setState(() {
      _recording = false;
      _sending = true;
    });
    String? recordingPath;
    try {
      final path = await _recorder.stop();
      final recordingStartedAt = _recordingStartedAt;
      final duration = recordingStartedAt == null
          ? 0
          : DateTime.now().difference(recordingStartedAt).inMilliseconds;
      _recordingStartedAt = null;
      if (path == null) throw const AuthException('لم يتم حفظ التسجيل الصوتي.');
      recordingPath = path;
      if (duration < 500 || duration > 180000)
        throw const AuthException(
          'يجب أن تكون الرسالة الصوتية بين نصف ثانية و3 دقائق.',
        );
      final file = File(path);
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 25 * 1024 * 1024)
        throw const AuthException(
          'حجم التسجيل غير صالح أو يتجاوز 25 ميغابايت.',
        );
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final storagePath =
          user.id +
          '/' +
          widget.conversationId +
          '/' +
          DateTime.now().microsecondsSinceEpoch.toString() +
          '.m4a';
      await _client.storage
          .from('hamsat-private-dm')
          .uploadBinary(
            storagePath,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'audio/mp4',
              upsert: false,
            ),
          );
      await _client.from('dm_messages').insert({
        'conversation_id': widget.conversationId,
        'sender_id': user.id,
        'body': 'رسالة صوتية',
        'message_type': 'voice',
        'media_path': storagePath,
        'media_type': 'audio/mp4',
        'media_size': bytes.length,
        'voice_duration_ms': duration,
      });
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (recordingPath != null) {
        try {
          final tempFile = File(recordingPath);
          if (await tempFile.exists()) await tempFile.delete();
        } catch (_) {}
      }
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickVoice() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['m4a', 'aac', 'ogg', 'webm', 'mp3', 'wav'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final file = result.files.single;
      if (file.size < 1 || file.size > 25 * 1024 * 1024 || file.bytes == null) {
        throw const AuthException(
          'حجم الملف الصوتي يجب ألا يتجاوز 25 ميغابايت.',
        );
      }
      if (mounted)
        setState(() {
          _selectedVoice = file;
          _selectedImage = null;
        });
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    final image = _selectedImage;
    final voice = _selectedVoice;
    if ((body.isEmpty && image == null && voice == null) ||
        _sending ||
        body.length > 2000)
      return;
    setState(() => _sending = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      if (voice != null) {
        final ext = (voice.extension ?? voice.name.split('.').last)
            .toLowerCase();
        final mime = switch (ext) {
          'm4a' => 'audio/mp4',
          'aac' => 'audio/aac',
          'ogg' => 'audio/ogg',
          'webm' => 'audio/webm',
          'mp3' => 'audio/mpeg',
          'wav' => 'audio/wav',
          _ => throw const AuthException('صيغة الملف الصوتي غير مدعومة.'),
        };
        final path =
            user.id +
            '/' +
            widget.conversationId +
            '/' +
            DateTime.now().microsecondsSinceEpoch.toString() +
            '.' +
            ext;
        await _client.storage
            .from('hamsat-private-dm')
            .uploadBinary(
              path,
              voice.bytes!,
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
        await _client.from('dm_messages').insert({
          'conversation_id': widget.conversationId,
          'sender_id': user.id,
          'body': body.isEmpty ? 'رسالة صوتية' : body,
          'message_type': 'voice',
          'media_path': path,
          'media_type': mime,
          'media_size': voice.size,
        });
      } else if (image != null) {
        final ext = image.name.split('.').last.toLowerCase();
        final mime = switch (ext) {
          'jpg' || 'jpeg' => 'image/jpeg',
          'png' => 'image/png',
          'webp' => 'image/webp',
          _ => throw const AuthException('الصيغ المدعومة JPG وPNG وWEBP فقط.'),
        };
        final path =
            user.id +
            '/' +
            widget.conversationId +
            '/' +
            DateTime.now().microsecondsSinceEpoch.toString() +
            '.' +
            ext;
        await _client.storage
            .from('hamsat-private-dm')
            .uploadBinary(
              path,
              await image.readAsBytes(),
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
        await _client.from('dm_messages').insert({
          'conversation_id': widget.conversationId,
          'sender_id': user.id,
          'body': body.isEmpty ? 'صورة' : body,
          'message_type': 'image',
          'media_path': path,
          'media_type': mime,
          'media_size': await image.length(),
        });
      } else {
        await _client.from('dm_messages').insert({
          'conversation_id': widget.conversationId,
          'sender_id': user.id,
          'body': body,
        });
      }
      _controller.clear();
      if (mounted)
        setState(() {
          _selectedImage = null;
          _selectedVoice = null;
        });
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    unawaited(_recorder.dispose());
    _selectedImage = null;
    _selectedVoice = null;
    final channel = _channel;
    if (channel != null) _client.removeChannel(channel);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.otherName),
      actions: [
        PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'privacy') _privacySettings();
            if (value == 'block') _toggleBlock();
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'privacy',
              child: Text(AppLocalizations.of(context)!.dmPrivacyTitle),
            ),
            if (widget.otherUserId != null)
              PopupMenuItem(
                value: 'block',
                child: Text(
                  _blocked
                      ? AppLocalizations.of(context)!.unblockMemberAction
                      : AppLocalizations.of(context)!.blockMemberAction,
                ),
              ),
          ],
          icon: const Icon(Icons.more_vert),
        ),
      ],
    ),
    body: Column(
      children: [
        if (_blocked)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            color: Colors.red.withValues(alpha: .12),
            child: Text(
              AppLocalizations.of(context)!.blockedBanner,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: HamsatApp.gold),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final m = _messages[index];
                    final mine = m['sender_id'] == _client.auth.currentUser?.id;
                    return Align(
                      alignment: mine
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.symmetric(
                          vertical: 9,
                          horizontal: 13,
                        ),
                        constraints: const BoxConstraints(maxWidth: 300),
                        decoration: BoxDecoration(
                          color: mine
                              ? const Color(0xFF285B53)
                              : HamsatApp.surface,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: PopupMenuButton<String>(
                                tooltip: AppLocalizations.of(
                                  context,
                                )!.messageOptions,
                                onSelected: (value) {
                                  if (value == 'options') _messageOptions(m);
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'options',
                                    child: Text(
                                      AppLocalizations.of(
                                        context,
                                      )!.messageOptions,
                                    ),
                                  ),
                                ],
                                icon: const Icon(
                                  Icons.more_horiz,
                                  size: 16,
                                  color: Colors.white54,
                                ),
                              ),
                            ),
                            if (m['message_type'] == 'image' &&
                                (m['media_url'] ?? '').toString().isNotEmpty)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  m['media_url'].toString(),
                                  width: 220,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const SizedBox(
                                    width: 180,
                                    height: 110,
                                    child: Center(
                                      child: Icon(Icons.broken_image_outlined),
                                    ),
                                  ),
                                ),
                              ),
                            if ((m['body'] ?? '').toString().isNotEmpty &&
                                m['body'] != 'صورة')
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(m['body'].toString()),
                              ),
                            if (m['message_type'] == 'voice' &&
                                (m['media_url'] ?? '').toString().isNotEmpty)
                              _VoiceMessage(
                                url: m['media_url'].toString(),
                                durationMs: m['voice_duration_ms'] as int?,
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_recording)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 0),
            child: Row(
              children: [
                const Icon(
                  Icons.fiber_manual_record,
                  color: Colors.redAccent,
                  size: 12,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.recordingVoiceMessage,
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: _cancelVoiceRecording,
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
              ],
            ),
          ),
        if (_selectedVoice != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 0),
            child: Row(
              children: [
                const Icon(Icons.audiotrack, color: HamsatApp.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedVoice!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: _sending
                      ? null
                      : () => setState(() => _selectedVoice = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        if (_selectedImage != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 12, 0),
            child: Row(
              children: [
                const Icon(Icons.image_outlined, color: HamsatApp.teal),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _selectedImage!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: _sending
                      ? null
                      : () => setState(() => _selectedImage = null),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
          ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                IconButton(
                  tooltip: _recording
                      ? AppLocalizations.of(context)!.stopAndSendRecording
                      : AppLocalizations.of(context)!.recordVoiceMessage,
                  onPressed: _sending || _blocked
                      ? null
                      : (_recording
                            ? _finishVoiceRecording
                            : _startVoiceRecording),
                  icon: Icon(
                    _recording ? Icons.stop_circle : Icons.mic_none,
                    color: _recording ? Colors.redAccent : HamsatApp.gold,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (_blocked) return;
                    if (value == 'image') _pickImage();
                    if (value == 'voice') _pickVoice();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'image',
                      child: Text(AppLocalizations.of(context)!.attachImage),
                    ),
                    PopupMenuItem(
                      value: 'voice',
                      child: Text(
                        AppLocalizations.of(context)!.attachVoiceMessage,
                      ),
                    ),
                  ],
                  icon: const Icon(Icons.attach_file, color: HamsatApp.gold),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    enabled: !_blocked,
                    maxLength: 2000,
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: _blocked
                          ? AppLocalizations.of(context)!.messagingBlockedHint
                          : AppLocalizations.of(context)!.writeMessage,
                    ),
                  ),
                ),
                IconButton.filled(
                  onPressed: _sending || _blocked ? null : _send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _VoiceMessage extends StatefulWidget {
  const _VoiceMessage({required this.url, this.durationMs});
  final String url;
  final int? durationMs;
  @override
  State<_VoiceMessage> createState() => _VoiceMessageState();
}

class _VoiceMessageState extends State<_VoiceMessage> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      controller.addListener(_changed);
      setState(() => _controller = controller);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller?.removeListener(_changed);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed)
      return Text(AppLocalizations.of(context)!.voiceMessagePlaybackFailed);
    if (controller == null)
      return const SizedBox(
        width: 170,
        height: 42,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    final position = controller.value.position;
    final duration = controller.value.duration;
    final remaining = duration - position;
    final seconds = remaining.inSeconds.clamp(0, 3600);
    return SizedBox(
      width: 220,
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              if (controller.value.isPlaying) {
                controller.pause();
              } else {
                if (controller.value.position >= controller.value.duration)
                  controller.seekTo(Duration.zero);
                controller.play();
              }
            },
            icon: Icon(
              controller.value.isPlaying
                  ? Icons.pause_circle
                  : Icons.play_circle,
              color: HamsatApp.gold,
              size: 30,
            ),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                VideoProgressIndicator(
                  controller,
                  allowScrubbing: true,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    (seconds ~/ 60).toString().padLeft(2, '0') +
                        ':' +
                        (seconds % 60).toString().padLeft(2, '0'),
                    style: const TextStyle(fontSize: 10, color: Colors.white60),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
