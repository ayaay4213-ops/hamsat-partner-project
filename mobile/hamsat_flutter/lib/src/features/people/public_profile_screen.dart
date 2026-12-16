import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import '../messages/inbox_screen.dart';

class PublicProfileScreen extends StatefulWidget {
  const PublicProfileScreen({super.key, required this.userId});
  final String userId;
  @override
  State<PublicProfileScreen> createState() => _PublicProfileScreenState();
}

class _PublicProfileScreenState extends State<PublicProfileScreen> {
  final _client = HamsatSupabase.client;
  Map<String, dynamic>? _profile;
  Map<String, dynamic> _stats = {};
  Map<String, dynamic> _progress = {};
  List<Map<String, dynamic>> _badges = [];
  List<Map<String, dynamic>> _items = [];
  String? _frameUrl;
  Map<String, dynamic>? _friendRequest;
  bool _following = false;
  bool _blocked = false;
  bool _loading = true;
  bool _working = false;
  String? _error;

  bool get _isSelf => widget.userId == _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted)
      setState(() {
        _loading = true;
        _error = null;
      });
    try {
      final me = _client.auth.currentUser?.id;
      if (me == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final results = await Future.wait<dynamic>([
        _client
            .from('profiles')
            .select(
              'id,public_id,handle,display_name,bio,country,avatar_url,cover_url,vip_level,wealth_level,charisma_level,color,equipped_profile_frame_id',
            )
            .eq('id', widget.userId)
            .single()
            .then((value) => value),
        _client.rpc(
          'get_profile_stats',
          params: {'p_profile_id': widget.userId},
        ),
        _client
            .from('user_progress')
            .select('xp,level')
            .eq('user_id', widget.userId)
            .maybeSingle()
            .then((value) => value),
        _client
            .from('user_badges')
            .select(
              'earned_at,badge:badge_catalog(id,name,description,icon,rarity)',
            )
            .eq('user_id', widget.userId)
            .order('earned_at', ascending: false)
            .then((value) => value),
        _client
            .from('user_inventory')
            .select('item:shop_items(id,name,item_type,rarity,image_url)')
            .eq('user_id', widget.userId)
            .order('purchased_at', ascending: false)
            .limit(12)
            .then((value) => value),
        if (!_isSelf)
          _client
              .from('friend_requests')
              .select('id,sender_id,receiver_id,status')
              .inFilter('status', ['pending', 'accepted'])
              .or(
                'and(sender_id.eq.' +
                    me +
                    ',receiver_id.eq.' +
                    widget.userId +
                    '),and(sender_id.eq.' +
                    widget.userId +
                    ',receiver_id.eq.' +
                    me +
                    ')',
              )
              .maybeSingle()
              .then((value) => value)
        else
          Future.value(null),
        if (!_isSelf)
          _client
              .from('user_follows')
              .select('follower_id')
              .eq('follower_id', me)
              .eq('followed_id', widget.userId)
              .maybeSingle()
        else
          Future.value(null),
        if (!_isSelf)
          _client
              .from('user_blocks')
              .select('blocked_id')
              .eq('blocker_id', me)
              .eq('blocked_id', widget.userId)
              .maybeSingle()
        else
          Future.value(null),
      ]);
      final loadedProfile = results[0] as Map<String, dynamic>;
      final frameId = loadedProfile['equipped_profile_frame_id']?.toString();
      Map<String, dynamic>? frame;
      if (frameId != null) {
        try {
          frame = await _client
              .from('shop_items')
              .select('image_url')
              .eq('id', frameId)
              .eq('item_type', 'profile_frame')
              .maybeSingle();
        } catch (_) {}
      }
      final badgeRows = (results[3] as List)
          .map(
            (row) =>
                (row['badge'] as Map<String, dynamic>?) ?? <String, dynamic>{},
          )
          .where((row) => row['id'] != null)
          .toList();
      final itemRows = (results[4] as List)
          .map(
            (row) =>
                (row['item'] as Map<String, dynamic>?) ?? <String, dynamic>{},
          )
          .where((row) => row['id'] != null)
          .toList();
      if (mounted)
        setState(() {
          _profile = loadedProfile;
          _frameUrl = frame?['image_url']?.toString();
          _stats = results[1] as Map<String, dynamic>? ?? {};
          _progress =
              results[2] as Map<String, dynamic>? ?? {'xp': 0, 'level': 1};
          _badges = badgeRows;
          _items = itemRows;
          _friendRequest = results[5] as Map<String, dynamic>?;
          _following = results[6] != null;
          _blocked = results[7] != null;
          _loading = false;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await action();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _toggleFollow() => _run(() async {
    final me = _client.auth.currentUser!.id;
    if (_following) {
      await _client
          .from('user_follows')
          .delete()
          .eq('follower_id', me)
          .eq('followed_id', widget.userId);
    } else {
      await _client.from('user_follows').insert({
        'follower_id': me,
        'followed_id': widget.userId,
      });
    }
    await _load();
  });

  Future<void> _friendAction() => _run(() async {
    final me = _client.auth.currentUser!.id;
    final request = _friendRequest;
    if (request == null) {
      await _client.from('friend_requests').insert({
        'sender_id': me,
        'receiver_id': widget.userId,
      });
    } else if (request['status'] == 'pending' && request['receiver_id'] == me) {
      await _client
          .from('friend_requests')
          .update({
            'status': 'accepted',
            'responded_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', request['id'])
          .eq('receiver_id', me);
    } else if (request['status'] == 'pending' && request['sender_id'] == me) {
      throw const AuthException('طلب الصداقة بانتظار الرد.');
    } else if (request['status'] == 'accepted') {
      throw const AuthException('هذا العضو ضمن قائمة أصدقائك.');
    } else {
      await _client.from('friend_requests').insert({
        'sender_id': me,
        'receiver_id': widget.userId,
      });
    }
    await _load();
  });

  Future<void> _message() async {
    await _run(() async {
      final conversationId = await _client.rpc(
        'get_or_create_conversation',
        params: {'p_other_user': widget.userId},
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DirectChatScreen(
            conversationId: conversationId.toString(),
            otherName: _profile?['display_name']?.toString() ?? 'عضو',
            otherUserId: widget.userId,
          ),
        ),
      );
    });
  }

  Future<void> _toggleBlock() => _run(() async {
    final publicId = _profile?['public_id'];
    if (publicId == null) throw const AuthException('معرّف العضو غير متاح.');
    if (_blocked) {
      await _client.rpc(
        'unblock_user',
        params: {'p_target_public_id': publicId},
      );
    } else {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('حظر هذا العضو؟'),
          content: const Text('سيتم منع الرسائل والتواصل المباشر بينكما.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حظر'),
            ),
          ],
        ),
      );
      if (yes != true) return;
      await _client.rpc('block_user', params: {'p_target_public_id': publicId});
    }
    await _load();
  });

  Future<void> _report() async {
    final details = TextEditingController();
    var reason = 'other';
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('الإبلاغ عن العضو'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: reason,
                decoration: const InputDecoration(labelText: 'السبب'),
                items: const [
                  DropdownMenuItem(
                    value: 'harassment',
                    child: Text('إساءة أو مضايقة'),
                  ),
                  DropdownMenuItem(
                    value: 'spam',
                    child: Text('رسائل مزعجة أو احتيال'),
                  ),
                  DropdownMenuItem(
                    value: 'inappropriate',
                    child: Text('محتوى غير مناسب'),
                  ),
                  DropdownMenuItem(value: 'other', child: Text('أخرى')),
                ],
                onChanged: (v) => refresh(() => reason = v ?? reason),
              ),
              TextField(
                controller: details,
                maxLines: 3,
                maxLength: 1000,
                decoration: const InputDecoration(labelText: 'التفاصيل'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, {
                'reason': reason,
                'details': details.text.trim(),
              }),
              child: const Text('إرسال البلاغ'),
            ),
          ],
        ),
      ),
    );
    final text = details.text.trim();
    details.dispose();
    if (result == null) return;
    if ((result['details'] ?? text).trim().length < 5) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('اكتبي تفاصيل البلاغ أولًا.')),
        );
      return;
    }
    await _run(() async {
      await _client.rpc(
        'report_user',
        params: {
          'p_target_public_id': _profile?['public_id'],
          'p_reason': result['reason'],
          'p_details': result['details'] ?? text,
        },
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال البلاغ إلى فريق همسات.')),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = _profile ?? <String, dynamic>{};
    final name = p['display_name']?.toString().trim().isNotEmpty == true
        ? p['display_name'].toString()
        : 'عضو همسات';
    final avatar = p['avatar_url']?.toString();
    final cover = p['cover_url']?.toString();
    final frame = p['equipped_profile_frame_id']?.toString();
    final request = _friendRequest;
    final friendLabel = request == null
        ? 'إضافة صديق'
        : request['status'] == 'accepted'
        ? 'صديق'
        : request['status'] == 'pending' &&
              request['receiver_id'] == _client.auth.currentUser?.id
        ? 'قبول الطلب'
        : request['status'] == 'pending'
        ? 'بانتظار الرد'
        : 'إضافة صديق';
    return Scaffold(
      appBar: AppBar(
        title: const Text('الملف الشخصي'),
        actions: [
          if (!_isSelf && !_loading)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'block') _toggleBlock();
                if (value == 'report') _report();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'block',
                  child: Text(_blocked ? 'إلغاء الحظر' : 'حظر العضو'),
                ),
                const PopupMenuItem(
                  value: 'report',
                  child: Text('الإبلاغ عن العضو'),
                ),
              ],
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            )
          : _error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: _load,
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    height: 145,
                    decoration: BoxDecoration(
                      color: HamsatApp.surface,
                      borderRadius: BorderRadius.circular(18),
                      image: cover != null && cover.isNotEmpty
                          ? DecorationImage(
                              image: NetworkImage(cover),
                              fit: BoxFit.cover,
                              colorFilter: const ColorFilter.mode(
                                Color(0x66000000),
                                BlendMode.darken,
                              ),
                            )
                          : null,
                    ),
                    alignment: Alignment.bottomCenter,
                    child: Transform.translate(
                      offset: const Offset(0, 38),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: HamsatApp.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: frame != null
                                ? HamsatApp.gold
                                : HamsatApp.teal,
                            width: 2,
                          ),
                        ),
                        child: SizedBox(
                          width: 92,
                          height: 92,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 42,
                                backgroundColor: HamsatApp.teal,
                                backgroundImage:
                                    avatar != null && avatar.isNotEmpty
                                    ? NetworkImage(avatar)
                                    : null,
                                child: avatar == null || avatar.isEmpty
                                    ? Text(
                                        name.characters.first,
                                        style: const TextStyle(fontSize: 28),
                                      )
                                    : null,
                              ),
                              if ((_frameUrl ?? '').isNotEmpty)
                                Image.network(
                                  _frameUrl!,
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.contain,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 48),
                  Center(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      '@' + (p['handle'] ?? 'member').toString(),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: HamsatApp.teal),
                    ),
                  ),
                  Center(
                    child: Text(
                      'HAMSAT-' +
                          (p['public_id'] ?? '').toString().padLeft(6, '0'),
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if ((p['bio'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        p['bio'].toString(),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if ((p['country'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Text(
                        p['country'].toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _ProfileNumber(
                        label: 'يتابع',
                        value: _stats['following'] ?? 0,
                      ),
                      _ProfileNumber(
                        label: 'المتابعون',
                        value: _stats['followers'] ?? 0,
                      ),
                      _ProfileNumber(
                        label: 'الأصدقاء',
                        value: _stats['friends'] ?? 0,
                      ),
                      _ProfileNumber(
                        label: 'الزوار',
                        value: _stats['visitors'] ?? 0,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      _Level(label: 'VIP', value: p['vip_level'] ?? 0),
                      _Level(label: 'الثروة', value: p['wealth_level'] ?? 1),
                      _Level(
                        label: 'الكاريزما',
                        value: p['charisma_level'] ?? 1,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: HamsatApp.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.stars_rounded,
                                color: HamsatApp.gold,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(child: Text('مستوى العضوية')),
                              Text(
                                'LV.' + (_progress['level'] ?? 1).toString(),
                                style: const TextStyle(
                                  color: HamsatApp.gold,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              (_progress['xp'] ?? 0).toString() + ' XP',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          if (_badges.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: _badges
                                  .take(8)
                                  .map(
                                    (b) => Chip(
                                      avatar: Text(
                                        b['icon']?.toString() ?? '✦',
                                      ),
                                      label: Text(
                                        b['name']?.toString() ?? 'شارة',
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          if (_items.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 78,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: _items
                                    .map(
                                      (item) => Padding(
                                        padding:
                                            const EdgeInsetsDirectional.only(
                                              end: 10,
                                            ),
                                        child: SizedBox(
                                          width: 70,
                                          child: Column(
                                            children: [
                                              CircleAvatar(
                                                radius: 22,
                                                backgroundImage:
                                                    (item['image_url'] ?? '')
                                                        .toString()
                                                        .isNotEmpty
                                                    ? NetworkImage(
                                                        item['image_url']
                                                            .toString(),
                                                      )
                                                    : null,
                                                child:
                                                    (item['image_url'] ?? '')
                                                        .toString()
                                                        .isEmpty
                                                    ? const Icon(
                                                        Icons.auto_awesome,
                                                      )
                                                    : null,
                                              ),
                                              Text(
                                                item['name']?.toString() ??
                                                    'عنصر',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!_isSelf) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: _working || _blocked
                                ? null
                                : _toggleFollow,
                            child: Text(
                              _following ? 'إلغاء المتابعة' : 'متابعة',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonal(
                            onPressed:
                                _working ||
                                    _blocked ||
                                    request?['status'] == 'accepted' ||
                                    (request?['status'] == 'pending' &&
                                        request?['sender_id'] ==
                                            _client.auth.currentUser?.id)
                                ? null
                                : _friendAction,
                            child: Text(friendLabel),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _working || _blocked ? null : _message,
                      icon: const Icon(Icons.chat_bubble_outline),
                      label: Text(_blocked ? 'التواصل محظور' : 'مراسلة خاصة'),
                    ),
                  ],
                  if (_working)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(
                        child: CircularProgressIndicator(color: HamsatApp.gold),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _ProfileNumber extends StatelessWidget {
  const _ProfileNumber({required this.label, required this.value});
  final String label;
  final dynamic value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value.toString(),
          style: const TextStyle(
            color: HamsatApp.gold,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 10),
        ),
      ],
    ),
  );
}

class _Level extends StatelessWidget {
  const _Level({required this.label, required this.value});
  final String label;
  final dynamic value;
  @override
  Widget build(BuildContext context) =>
      Chip(label: Text(label + ' ' + value.toString()));
}
