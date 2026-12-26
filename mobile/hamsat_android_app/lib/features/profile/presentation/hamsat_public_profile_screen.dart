import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../messages/presentation/hamsat_inbox_screen.dart';
import '../../moments/presentation/hamsat_moments_screen.dart';

class HamsatPublicProfileScreen extends StatefulWidget {
  const HamsatPublicProfileScreen({super.key, required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<HamsatPublicProfileScreen> createState() => _HamsatPublicProfileScreenState();
}

class _HamsatPublicProfileScreenState extends State<HamsatPublicProfileScreen> {
  bool _loading = true;
  bool _busy = false;
  bool _following = false;
  bool _blocked = false;
  String? _frameUrl;
  String _friendState = 'none';
  String? _friendRequestId;
  Map<String, dynamic> _stats = const {};

  SupabaseClient get _client => HamsatSupabase.client;
  String get _userId => _client.auth.currentUser?.id ?? '';
  String get _targetId => widget.profile['id']?.toString() ?? '';
  String get _publicId => widget.profile['public_id']?.toString() ?? '';
  String get _displayName => (widget.profile['display_name'] ?? widget.profile['handle'] ?? 'عضو همسات').toString();
  String get _avatar => widget.profile['avatar_url']?.toString() ?? '';
  String get _cover => widget.profile['cover_url']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _frameUrl = widget.profile['profile_frame_url']?.toString();
    _loadState();
  }

  Future<void> _loadState() async {
    if (_userId.isEmpty || _targetId.isEmpty) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final follow = await _client.from('user_follows').select('follower_id')
          .eq('follower_id', _userId).eq('followed_id', _targetId).maybeSingle();
      final request = await _client.from('friend_requests')
          .select('id,sender_id,receiver_id,status')
          .or('and(sender_id.eq.$_userId,receiver_id.eq.$_targetId),and(sender_id.eq.$_targetId,receiver_id.eq.$_userId)')
          .maybeSingle();
      final rawStats = await _client.rpc('get_profile_stats', params: {'p_profile_id': _targetId});
      final blockRow = await _client.from('user_blocks').select('blocked_id')
          .eq('blocker_id', _userId).eq('blocked_id', _targetId).maybeSingle();
      final frameId = widget.profile['equipped_profile_frame_id']?.toString() ?? '';
      if ((_frameUrl == null || _frameUrl!.isEmpty) && frameId.isNotEmpty) {
        final frame = await _client.from('shop_items').select('image_url')
            .eq('id', frameId).eq('item_type', 'profile_frame').maybeSingle();
        _frameUrl = frame?['image_url']?.toString();
      }
      if (!mounted) return;
      setState(() {
        _following = follow != null;
        _blocked = blockRow != null;
        _friendRequestId = request?['id']?.toString();
        if (request?['status'] == 'accepted') {
          _friendState = 'accepted';
        } else if (request?['status'] == 'pending' && request?['sender_id'] == _userId) {
          _friendState = 'outgoing';
        } else if (request?['status'] == 'pending' && request?['receiver_id'] == _userId) {
          _friendState = 'incoming';
        } else {
          _friendState = 'none';
        }
        _stats = rawStats is Map ? Map<String, dynamic>.from(rawStats) : const {};
        _loading = false;
      });
    } catch (error) {
      if (mounted) setState(() => _loading = false);
      _notice('تعذر تحميل بيانات العضو: $error');
    }
  }

  void _notice(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value, textDirection: TextDirection.rtl)),
    );
  }

  Future<void> _toggleFollow() async {
    if (_busy || _userId.isEmpty || _targetId.isEmpty) return;
    setState(() => _busy = true);
    try {
      if (_following) {
        await _client.from('user_follows').delete()
            .eq('follower_id', _userId).eq('followed_id', _targetId);
      } else {
        await _client.from('user_follows').insert({
          'follower_id': _userId,
          'followed_id': _targetId,
        });
      }
      if (mounted) setState(() => _following = !_following);
    } catch (error) {
      _notice('تعذر تحديث المتابعة: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendFriendRequest() async {
    if (_busy || _friendState == 'outgoing' || _friendState == 'accepted') return;
    setState(() => _busy = true);
    try {
      if (_friendState == 'incoming' && _friendRequestId != null) {
        await _client.from('friend_requests').update({
          'status': 'accepted',
          'responded_at': DateTime.now().toUtc().toIso8601String(),
        }).eq('id', _friendRequestId!);
        setState(() => _friendState = 'accepted');
        _notice('تم قبول طلب الصداقة.');
      } else {
        await _client.from('friend_requests').insert({
          'sender_id': _userId,
          'receiver_id': _targetId,
        });
        setState(() => _friendState = 'outgoing');
        _notice('تم إرسال طلب الصداقة.');
      }
    } catch (error) {
      _notice('تعذر إرسال طلب الصداقة: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _inviteCoupleSpace() async {
    if (_busy || _userId.isEmpty || _targetId.isEmpty) return;
    setState(() => _busy = true);
    try {
      final existing = await _client.from('couple_spaces')
          .select('id,status')
          .or('and(owner_id.eq.$_userId,partner_id.eq.$_targetId),and(owner_id.eq.$_targetId,partner_id.eq.$_userId)')
          .inFilter('status', ['pending', 'active'])
          .limit(1)
          .maybeSingle();
      if (existing != null) {
        _notice(existing['status'] == 'active'
            ? 'توجد مساحة CP نشطة بالفعل بينكما.'
            : 'هناك دعوة CP معلّقة بالفعل.');
        return;
      }
      await _client.from('couple_spaces').insert({
        'owner_id': _userId,
        'partner_id': _targetId,
        'status': 'pending',
      });
      _notice('تم إرسال دعوة مساحة CP.');
    } catch (error) {
      _notice('تعذر إرسال دعوة CP: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _requestId() {
    final bytes = List<int>.generate(16, (_) => math.Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _sendGift() async {
    if (_busy) return;
    try {
      final gifts = List<Map<String, dynamic>>.from(await _client.from('gifts')
          .select('id,name,price,icon').eq('active', true).order('price').limit(50));
      if (!mounted) return;
      if (gifts.isEmpty) {
        _notice('لا توجد هدايا متاحة حالياً.');
        return;
      }
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: HamsatColors.surface,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .65,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('اختاري هدية لإرسالها',
                    style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900, fontSize: 16)),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: gifts.length,
                    separatorBuilder: (_, __) => Divider(height: 1, color: HamsatColors.gold.withValues(alpha: .12)),
                    itemBuilder: (_, index) {
                      final gift = gifts[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFF392817),
                          child: Text((gift['icon'] ?? '🎁').toString(), style: const TextStyle(fontSize: 21)),
                        ),
                        title: Text((gift['name'] ?? 'هدية').toString(),
                          style: const TextStyle(color: Color(0xFFF4E7CC))),
                        subtitle: Text('${gift['price'] ?? 0} عملة',
                          style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        onTap: () async {
                          Navigator.pop(sheetContext);
                          await _sendSelectedGift(gift);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      _notice('تعذر تحميل الهدايا: $error');
    }
  }

  Future<void> _sendSelectedGift(Map<String, dynamic> gift) async {
    setState(() => _busy = true);
    try {
      final result = await _client.rpc('send_gift', params: {
        'p_recipient': _targetId,
        'p_gift_id': gift['id'].toString(),
        'p_quantity': 1,
        'p_request_id': _requestId(),
      });
      final data = result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
      _notice('تم إرسال الهدية إلى $_displayName. الإجمالي: ${data['total_price'] ?? gift['price'] ?? 0}');
    } catch (error) {
      _notice('تعذر إرسال الهدية: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openConversation() async {
    if (_busy || _userId.isEmpty || _targetId.isEmpty) return;
    setState(() => _busy = true);
    try {
      final conversationId = await _client.rpc('get_or_create_conversation', params: {
        'p_other_user': _targetId,
      });
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HamsatConversationScreen(
          conversationId: conversationId.toString(),
          title: _displayName,
          otherUserId: _targetId,
        ),
      ));
    } catch (error) {
      _notice('تعذر فتح المحادثة: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reportUser() async {
    if (_publicId.isEmpty) {
      _notice('معرّف العضو غير متاح للإبلاغ.');
      return;
    }
    const reasons = {
      'spam': 'رسائل مزعجة',
      'harassment': 'إساءة أو مضايقة',
      'inappropriate_content': 'محتوى غير مناسب',
      'other': 'سبب آخر',
    };
    String reason = 'other';
    final details = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: const Text('الإبلاغ عن العضو', style: TextStyle(color: HamsatColors.gold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: reason,
                dropdownColor: HamsatColors.surface,
                items: reasons.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                onChanged: (value) { if (value != null) setDialogState(() => reason = value); },
              ),
              TextField(
                controller: details,
                maxLines: 3,
                maxLength: 500,
                decoration: const InputDecoration(hintText: 'تفاصيل إضافية (اختياري)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('إرسال')),
          ],
        ),
      ),
    );
    if (confirmed == true) {
      try {
        await _client.rpc('report_user', params: {
          'p_target_public_id': int.tryParse(_publicId) ?? _publicId,
          'p_reason': reason,
          'p_details': details.text.trim(),
        });
        _notice('تم إرسال البلاغ للمراجعة.');
      } catch (error) {
        _notice('تعذر إرسال البلاغ: $error');
      }
    }
    details.dispose();
  }

  Future<void> _toggleBlockUser() async {
    if (_publicId.isEmpty || _busy) return;
    final action = _blocked ? 'إلغاء الحظر' : 'حظر العضو';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(action, style: const TextStyle(color: HamsatColors.gold)),
        content: Text(
          _blocked
              ? 'هل تريدين إلغاء حظر $_displayName؟'
              : 'هل تريدين حظر $_displayName؟ لن تظهر لك تفاعلاته بعد الحظر.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_blocked ? 'إلغاء الحظر' : 'حظر')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _client.rpc(_blocked ? 'unblock_user' : 'block_user', params: {
        'p_target_public_id': int.tryParse(_publicId) ?? _publicId,
      });
      if (mounted) {
        setState(() => _blocked = !_blocked);
        _notice(_blocked ? 'تم حظر العضو.' : 'تم إلغاء الحظر.');
      }
    } catch (error) {
      _notice('تعذر تحديث الحظر: $error');
    }
  }

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(value, style: const TextStyle(color: Color(0xFFFFE5AE), fontSize: 15, fontWeight: FontWeight.w900)),
        const SizedBox(height: 3),
        Text(label, style: const TextStyle(color: Color(0xFFB9A98D), fontSize: 10)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final vip = (widget.profile['vip_level'] as num?)?.toInt() ?? 0;
    final country = widget.profile['country']?.toString() ?? '';
    final bio = widget.profile['bio']?.toString() ?? '';
    final handle = widget.profile['handle']?.toString() ?? '';
    final charisma = (widget.profile['charisma_level'] as num?)?.toInt() ?? 0;
    final wealth = (widget.profile['wealth_level'] as num?)?.toInt() ?? 0;
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        backgroundColor: HamsatColors.scaffoldTop,
        foregroundColor: HamsatColors.gold,
        title: const Text('ملف عضو همسات'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) => value == 'report' ? _reportUser() : _toggleBlockUser(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'report', child: Text('إبلاغ')),
              PopupMenuItem(value: 'block', child: Text('حظر / إلغاء الحظر')),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: HamsatColors.gold))
          : ListView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: HamsatColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
                  ),
                  child: Column(
                    children: [
                      Container(
                        height: 130,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                          gradient: const LinearGradient(
                            colors: [Color(0xFF49351C), Color(0xFF18130C)],
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                          ),
                          image: _cover.isNotEmpty
                              ? DecorationImage(image: NetworkImage(_cover), fit: BoxFit.cover)
                              : null,
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -39),
                        child: SizedBox(
                          width: 110,
                          height: 110,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor: const Color(0xFF3A2A19),
                                backgroundImage: _avatar.startsWith('https://') ? NetworkImage(_avatar) : null,
                                child: _avatar.startsWith('https://') ? null :
                                  const Icon(Icons.person_rounded, color: HamsatColors.gold, size: 38),
                              ),
                              if (_frameUrl != null && _frameUrl!.isNotEmpty)
                                Image.network(_frameUrl!, width: 110, height: 110, fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                            ],
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -27),
                        child: Column(
                          children: [
                            Text(_displayName, style: const TextStyle(
                              color: Color(0xFFF4E7CC), fontSize: 20, fontWeight: FontWeight.w900)),
                            if (handle.isNotEmpty)
                              Text('@$handle', textDirection: TextDirection.ltr,
                                style: const TextStyle(color: HamsatColors.gold, fontSize: 12)),
                            if (_publicId.isNotEmpty)
                              Text('ID: $_publicId', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            if (country.isNotEmpty || vip > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text([
                                  if (country.isNotEmpty) country,
                                  if (vip > 0) 'VIP $vip',
                                  if (wealth > 0) 'الثروة $wealth',
                                ].join(' · '), style: const TextStyle(color: Color(0xFFB9A98D), fontSize: 11)),
                              ),
                            if (bio.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                                child: Text(bio, textAlign: TextAlign.center,
                                  style: const TextStyle(color: Color(0xFFE9DFC9), height: 1.5)),
                              ),
                            const SizedBox(height: 13),
                            Row(
                              children: [
                                _stat('${_stats['following'] ?? 0}', 'المتابعة'),
                                _stat('${_stats['followers'] ?? 0}', 'المعجبون'),
                                _stat('${_stats['charisma'] ?? charisma}', 'الكاريزما'),
                              ],
                            ),
                            const SizedBox(height: 12),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _busy ? null : _toggleFollow,
                      icon: Icon(_following ? Icons.person_remove_alt_1_rounded : Icons.person_add_alt_1_rounded),
                      label: Text(_following ? 'إلغاء المتابعة' : 'متابعة'),
                      style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy || _friendState == 'outgoing' || _friendState == 'accepted' ? null : _sendFriendRequest,
                      icon: Icon(_friendState == 'accepted' ? Icons.check_circle : Icons.favorite_border_rounded),
                      label: Text({
                        'accepted': 'صديق',
                        'outgoing': 'تم إرسال الطلب',
                        'incoming': 'قبول الصداقة',
                      }[_friendState] ?? 'طلب صداقة'),
                      style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _openConversation,
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                      label: const Text('رسالة'),
                      style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _sendGift,
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: const Text('إهداء'),
                      style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
                    ),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _inviteCoupleSpace,
                      icon: const Icon(Icons.favorite_rounded),
                      label: const Text('مساحة CP'),
                      style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: HamsatColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
                  ),
                  child: Row(
                    textDirection: TextDirection.rtl,
                    children: [
                      const Icon(Icons.auto_awesome_rounded, color: HamsatColors.gold),
                      const SizedBox(width: 9),
                      const Expanded(child: Text('لحظات العضو',
                        style: TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w800))),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                          builder: (_) => HamsatMomentsScreen(profileId: _targetId),
                        )),
                        child: const Text('عرض الكل'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
