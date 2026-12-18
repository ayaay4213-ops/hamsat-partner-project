import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatAdminScreen extends StatefulWidget {
  const HamsatAdminScreen({super.key});
  @override
  State<HamsatAdminScreen> createState() => _HamsatAdminScreenState();
}

class _HamsatAdminScreenState extends State<HamsatAdminScreen> {
  late Future<_AdminData> _data;
  bool _creatingAgency = false;
  final TextEditingController _userSearch = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loadingUsers = false;
  final TextEditingController _roomSearch = TextEditingController();
  Map<String, dynamic>? _selectedRoom;
  List<Map<String, dynamic>> _roomMembers = [];
  bool _loadingRoom = false;
  final TextEditingController _giftPublicId = TextEditingController();
  final TextEditingController _giftReason = TextEditingController();
  List<Map<String, dynamic>> _giftItems = [];
  String? _selectedGiftItemId;
  bool _grantingGift = false;
  bool _loadingGiftItems = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  @override
  void dispose() {
    _userSearch.dispose();
    _roomSearch.dispose();
    _giftPublicId.dispose();
    _giftReason.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, textDirection: TextDirection.rtl)),
    );
  }

  Future<void> _loadGiftItems() async {
    if (_loadingGiftItems) return;
    _loadingGiftItems = true;
    try {
      final client = HamsatSupabase.client;
      final activeItems = List<Map<String, dynamic>>.from(
        await client.from('shop_items')
            .select('id,name,item_type,active,duration_days,image_url,animation_url')
            .eq('active', true)
            .neq('item_type', 'entrance'),
      );
      final videoEntrances = List<Map<String, dynamic>>.from(
        await client.from('shop_items')
            .select('id,name,item_type,active,duration_days,image_url,animation_url')
            .eq('item_type', 'entrance')
            .not('animation_url', 'is', null),
      );
      final items = [...activeItems, ...videoEntrances]
        ..sort((a, b) =>
          (a['item_type'] ?? '').toString().compareTo((b['item_type'] ?? '').toString()) != 0
            ? (a['item_type'] ?? '').toString().compareTo((b['item_type'] ?? '').toString())
            : (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      if (!mounted) return;
      setState(() {
        _giftItems = items;
        if (!_giftItems.any((item) => item['id'].toString() == _selectedGiftItemId)) {
          _selectedGiftItemId = _giftItems.isEmpty ? null : _giftItems.first['id'].toString();
        }
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحميل كتالوج الإهداء: $error')),
        );
      }
    } finally {
      _loadingGiftItems = false;
    }
  }

  String _giftRequestId() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _grantShopItem() async {
    if (_grantingGift) return;
    final raw = _giftPublicId.text.trim().toUpperCase();
    final digits = raw.replaceFirst(RegExp(r'^HAMSAT-'), '');
    final publicId = int.tryParse(digits);
    if (publicId == null || publicId <= 0) {
      _showNotice('أدخلي معرّفاً صحيحاً مثل HAMSAT-000007.');
      return;
    }
    final itemId = _selectedGiftItemId;
    final matchingItems = _giftItems.where((entry) => entry['id'].toString() == itemId);
    final item = matchingItems.isEmpty ? null : matchingItems.first;
    if (item == null) {
      _showNotice('اختاري عنصراً متاحاً من الكتالوج.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('تأكيد الإهداء الإداري', style: TextStyle(color: HamsatColors.gold)),
        content: Text(
          'إرسال «${item['name']}» إلى HAMSAT-${digits.padLeft(6, '0')}؟ سيضاف إلى حقيبة العضو دون خصم Coins.',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFF4E7CC)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
            child: const Text('إرسال الهدية'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _grantingGift = true);
    try {
      final result = await HamsatSupabase.client.rpc('admin_grant_shop_item', params: {
        'p_public_id': publicId,
        'p_item_id': itemId,
        'p_request_id': _giftRequestId(),
        'p_reason': _giftReason.text.trim().isEmpty ? null : _giftReason.text.trim(),
      });
      final payload = Map<String, dynamic>.from(result as Map);
      if (payload['success'] != true) {
        throw Exception('لم يؤكد الخادم إتمام الإهداء.');
      }
      _giftPublicId.clear();
      _giftReason.clear();
      _showNotice('تم إرسال «${payload['item_name'] ?? item['name']}» إلى HAMSAT-${digits.padLeft(6, '0')} دون خصم Coins.');
    } catch (error) {
      _showNotice('تعذّر إرسال الهدية: $error');
    } finally {
      if (mounted) setState(() => _grantingGift = false);
    }
  }

  Widget _adminItemGiftGrant() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(children: [
          Icon(Icons.card_giftcard_rounded, color: HamsatColors.gold, size: 23),
          SizedBox(width: 8),
          Text('إهداء العناصر والدخوليات بالـ ID',
            style: TextStyle(color: HamsatColors.gold, fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        const Text('يصل العنصر إلى حقيبة العضو دون خصم Coins من رصيده.',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 12),
        TextField(
          controller: _giftPublicId,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'معرّف العضو (HAMSAT-000007)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _selectedGiftItemId,
          isExpanded: true,
          dropdownColor: HamsatColors.surface,
          decoration: const InputDecoration(labelText: 'العنصر من الكتالوج', border: OutlineInputBorder()),
          items: _giftItems.map((item) => DropdownMenuItem<String>(
            value: item['id'].toString(),
            child: Text('${item['name']} · ${item['item_type']}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFF4E7CC))),
          )).toList(),
          onChanged: _loadingGiftItems ? null : (value) => setState(() => _selectedGiftItemId = value),
        ),
        if (_giftItems.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('لا توجد عناصر نشطة أو دخوليات فيديو متاحة للإهداء حالياً.',
              textDirection: TextDirection.rtl,
              style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _giftReason,
          maxLength: 300,
          maxLines: 2,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'سبب الإهداء (اختياري)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _grantingGift || _loadingGiftItems || _giftItems.isEmpty ? null : _grantShopItem,
          icon: _grantingGift
            ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.send_rounded),
          label: Text(_grantingGift ? 'جارٍ الإرسال...' : 'إرسال الهدية'),
          style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _loadingGiftItems ? null : _loadGiftItems,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('تحديث الكتالوج'),
          ),
        ),
      ],
    ),
  );

  Future<void> _searchUsers() async {
    if (_loadingUsers) return;
    setState(() => _loadingUsers = true);
    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-user-directory',
        body: {
          'search': _userSearch.text.trim(),
          'offset': 0,
          'limit': 50,
        },
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final rows = List<Map<String, dynamic>>.from(payload['users'] as List? ?? const []);
      if (mounted) setState(() => _users = rows);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر البحث في دليل الأعضاء: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _moderateUser(
    Map<String, dynamic> user, {
    required String action,
    bool? banned,
  }) async {
    final reasonController = TextEditingController();
    final label = action == 'kick'
        ? 'إنهاء جلسة العضو'
        : (banned == true ? 'حظر العضو' : 'رفع الحظر عن العضو');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(label, style: const TextStyle(color: HamsatColors.gold)),
        content: TextField(
          controller: reasonController,
          maxLength: 300,
          maxLines: 3,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'السبب (اختياري)',
            hintText: 'اكتبي سبب الإجراء',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;

    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-user-moderate',
        body: {
          'user_id': user['id'].toString(),
          'action': action,
          'banned': banned ?? false,
          'reason': reason,
        },
      );
      final payload = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      await _searchUsers();
      if (mounted) {
        final warning = payload['warning']?.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warning?.isNotEmpty == true
              ? warning!
              : (action == 'kick' ? 'تم إنهاء جلسة العضو.' : 'تم تحديث حالة العضو.'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنفيذ الإجراء: $error')),
        );
      }
    }
  }

  Widget _userDirectory() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('دليل الأعضاء وإدارة الحسابات',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: TextField(
            controller: _userSearch,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'ابحثي بالاسم أو المعرّف العام',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _searchUsers(),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _loadingUsers ? null : _searchUsers,
            icon: _loadingUsers
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
        if (_users.isNotEmpty) ...[
          const SizedBox(height: 8),
          ..._users.map((user) {
            final isBanned = user['is_banned'] == true;
            final name = (user['display_name'] ?? 'عضو همسات').toString();
            final publicId = (user['public_id'] ?? '—').toString();
            return Container(
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: HamsatColors.gold.withValues(alpha: .12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(name, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                  Text('ID $publicId • ${isBanned ? 'محظور' : 'نشط'}',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(color: isBanned ? Colors.orangeAccent : Colors.white54, fontSize: 11)),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      OutlinedButton(
                        onPressed: () => _moderateUser(user, action: 'moderate', banned: !isBanned),
                        child: Text(isBanned ? 'رفع الحظر' : 'حظر'),
                      ),
                      OutlinedButton(
                        onPressed: () => _moderateUser(user, action: 'kick'),
                        child: const Text('إنهاء الجلسة'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ] else if (!_loadingUsers) ...[
          const SizedBox(height: 8),
          const Text('اكتبي اسم العضو أو معرّفه ثم اضغطي بحث.',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ],
    ),
  );

  Future<void> _searchRoom() async {
    final publicId = int.tryParse(_roomSearch.text.trim().replaceFirst(RegExp(r'^(ROOM-|#)', caseSensitive: false), ''));
    if (publicId == null || publicId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخلي معرّف الغرفة الرقمي بشكل صحيح.')),
      );
      return;
    }
    if (_loadingRoom) return;
    setState(() => _loadingRoom = true);
    try {
      final room = await HamsatSupabase.client.from('rooms')
          .select('id,public_id,title,owner_id')
          .eq('public_id', publicId)
          .maybeSingle();
      if (room == null) throw Exception('لم يتم العثور على الغرفة.');
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-room-moderation',
        body: {'action': 'list', 'room_id': room['id'].toString()},
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final members = List<Map<String, dynamic>>.from(payload['members'] as List? ?? const []);
      if (mounted) {
        setState(() {
          _selectedRoom = Map<String, dynamic>.from(room);
          _roomMembers = members;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحميل أعضاء الغرفة: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRoom = false);
    }
  }

  Future<void> _roomMemberAction(
    Map<String, dynamic> member,
    String action,
  ) async {
    final room = _selectedRoom;
    if (room == null) return;
    final profile = member['profile'] is Map
        ? Map<String, dynamic>.from(member['profile'] as Map)
        : <String, dynamic>{};
    final memberName = (profile['display_name'] ?? 'العضو').toString();
    final reasonController = TextEditingController();
    final label = switch (action) {
      'mute' => 'كتم المايك',
      'unmute' => 'إلغاء الكتم',
      _ => 'طرد من الغرفة',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(label, style: const TextStyle(color: HamsatColors.gold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('العضو: $memberName',
            style: const TextStyle(color: Color(0xFFF4E7CC))),
          TextField(
            controller: reasonController,
            maxLength: 300,
            maxLines: 2,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'السبب (اختياري)'),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;
    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-room-moderation',
        body: {
          'action': action,
          'room_id': room['id'].toString(),
          'participant_id': member['user_id'].toString(),
          'reason': reason,
        },
      );
      final payload = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      await _searchRoom();
      if (mounted) {
        final warning = payload['warning']?.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warning?.isNotEmpty == true
              ? warning!
              : (action == 'kick' ? 'تم طرد العضو من الغرفة.' : 'تم تحديث حالة المايك.'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنفيذ الإجراء: $error')),
        );
      }
    }
  }

  Widget _roomModeration() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('إدارة الغرف والأعضاء',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(
            controller: _roomSearch,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'رقم الغرفة (بدون ROOM-)',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _searchRoom(),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _loadingRoom ? null : _searchRoom,
            icon: _loadingRoom
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
        if (_selectedRoom != null) ...[
          const SizedBox(height: 10),
          Text('غرفة ${_selectedRoom!['public_id']} • ${_selectedRoom!['title']}',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
          if (_roomMembers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('لا يوجد أعضاء متصلون حالياً.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54)),
            ),
          ..._roomMembers.map((member) {
            final profile = member['profile'] is Map
                ? Map<String, dynamic>.from(member['profile'] as Map)
                : <String, dynamic>{};
            final name = (profile['display_name'] ?? 'عضو همسات').toString();
            final publicId = (profile['public_id'] ?? '—').toString();
            final isOwner = member['is_room_owner'] == true;
            final muted = member['muted'] == true;
            final seat = member['seat_no'] == null ? 'مستمع' : 'مقعد ${member['seat_no']}';
            return Container(
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(name, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                  Text('ID $publicId • $seat${muted ? ' • مكتوم' : ''}',
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  if (!isOwner)
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      children: [
                        OutlinedButton(
                          onPressed: () => _roomMemberAction(member, muted ? 'unmute' : 'mute'),
                          child: Text(muted ? 'إلغاء الكتم' : 'كتم المايك'),
                        ),
                        OutlinedButton(
                          onPressed: () => _roomMemberAction(member, 'kick'),
                          child: const Text('طرد'),
                        ),
                      ],
                    )
                  else
                    const Text('مضيفة الغرفة',
                      textAlign: TextAlign.end,
                      style: TextStyle(color: HamsatColors.gold, fontSize: 11)),
                ],
              ),
            );
          }),
        ],
      ],
    ),
  );

  Future<_AdminData> _load() async {
    final client = HamsatSupabase.client;
    final allowed = await client.rpc('is_admin') == true;
    if (!allowed) throw Exception('هذه الصفحة مخصصة للسوبر أدمن فقط.');
    await _loadGiftItems();
    final reports = List<Map<String, dynamic>>.from(await client
      .from('user_reports')
      .select('id,reporter_id,subject_user_id,room_id,reason,details,status,created_at')
      .order('created_at', ascending: false)
      .limit(100));
    final logins = List<Map<String, dynamic>>.from(await client.rpc(
      'admin_recent_logins', params: {'p_limit': 30}));
    final ids = <String>{
      ...reports.map((r) => r['reporter_id'].toString()),
      ...reports.where((r) => r['subject_user_id'] != null)
        .map((r) => r['subject_user_id'].toString()),
    }.toList();
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      List<Map<String, dynamic>>.from(await client.from('profiles')
        .select('id,public_id,display_name')
        .inFilter('id', ids));
    final byId = {for (final p in profiles) p['id'].toString(): p};
    final enriched = reports.map((r) => {
      ...r,
      'reporter': byId[r['reporter_id'].toString()],
      'subject': r['subject_user_id'] == null ? null : byId[r['subject_user_id'].toString()],
    }).toList();
    return _AdminData(reports: enriched, logins: logins);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _setReportStatus(int id, String status) async {
    try {
      await HamsatSupabase.client.rpc('admin_update_user_report', params: {
        'p_report_id': id,
        'p_status': status,
      });
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث البلاغ: $error')));
    }
  }

  Future<void> _createAgency() async {
    final name = TextEditingController();
    final publicId = TextEditingController();
    final agencyCommission = TextEditingController(text: '0');
    final agentCommission = TextEditingController(text: '0');
    String type = 'both';
    final form = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: const Text('إنشاء وكالة', style: TextStyle(color: HamsatColors.gold)),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, textDirection: TextDirection.rtl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'اسم الوكالة')),
            TextField(controller: publicId, keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'معرّف صاحب الوكالة')),
            DropdownButtonFormField<String>(
              value: type,
              dropdownColor: HamsatColors.surface,
              decoration: const InputDecoration(labelText: 'نوع الوكالة'),
              items: const [
                DropdownMenuItem(value: 'recharge', child: Text('شحن')),
                DropdownMenuItem(value: 'hosts', child: Text('مضيفون')),
                DropdownMenuItem(value: 'both', child: Text('شحن ومضيفون')),
              ],
              onChanged: (value) => setDialogState(() => type = value ?? 'both'),
            ),
            TextField(controller: agencyCommission, keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'عمولة الوكالة %')),
            TextField(controller: agentCommission, keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'عمولة الوكيل %')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, [
              name.text.trim(), publicId.text.trim(), type,
              agencyCommission.text.trim(), agentCommission.text.trim(),
            ]), child: const Text('إنشاء')),
          ],
        ),
      ),
    );
    name.dispose(); publicId.dispose(); agencyCommission.dispose(); agentCommission.dispose();
    if (form == null) return;
    final id = int.tryParse(form[1]);
    final c1 = double.tryParse(form[3]);
    final c2 = double.tryParse(form[4]);
    if (form[0].length < 2 || id == null || c1 == null || c2 == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تحققي من اسم الوكالة والمعرّف والعمولات.')));
      return;
    }
    setState(() => _creatingAgency = true);
    try {
      await HamsatSupabase.client.rpc('admin_create_agency', params: {
        'p_name': form[0],
        'p_type': form[2],
        'p_owner_public_id': id,
        'p_commission_percent': c1,
        'p_agent_commission_percent': c2,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إنشاء الوكالة.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إنشاء الوكالة: $error')));
    } finally {
      if (mounted) setState(() => _creatingAgency = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('لوحة الإدارة'),
      actions: [
        IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
      ],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_AdminData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 120),
            Center(child: Text(snapshot.error.toString(), textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.orangeAccent))),
          ]);
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
                ),
                child: Row(children: [
                  const Icon(Icons.admin_panel_settings, color: HamsatColors.gold, size: 30),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Super Admin', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800)),
                    Text('${data.reports.where((r) => r['status'] == 'open').length} بلاغ مفتوح',
                      style: const TextStyle(color: Colors.white60, fontSize: 12)),
                  ])),
                  FilledButton(
                    onPressed: _creatingAgency ? null : _createAgency,
                    style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold,
                      foregroundColor: const Color(0xFF171109)),
                    child: const Text('إنشاء وكالة'),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              _adminItemGiftGrant(),
              const SizedBox(height: 16),
              _userDirectory(),
              const SizedBox(height: 16),
              _roomModeration(),
              const SizedBox(height: 22),
              const Text('بلاغات الأعضاء والغرف', textDirection: TextDirection.rtl,
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (data.reports.isEmpty)
                const Padding(padding: EdgeInsets.all(20),
                  child: Center(child: Text('لا توجد بلاغات', style: TextStyle(color: Colors.white54))))
              else
                ...data.reports.map((r) {
                  final reporter = r['reporter'] as Map<String, dynamic>?;
                  final subject = r['subject'] as Map<String, dynamic>?;
                  final target = subject == null ? 'بلاغ غرفة: ${r['room_id']}' :
                    'المستخدم: ${subject['display_name']} • ID ${subject['public_id']}';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: HamsatColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: HamsatColors.gold.withValues(alpha: .14))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(target, textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                      Text('من: ${reporter?['display_name'] ?? 'عضو'} • السبب: ${r['reason']}',
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      if ((r['details'] ?? '').toString().isNotEmpty)
                        Text(r['details'].toString(), textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      const SizedBox(height: 7),
                      Wrap(spacing: 6, children: [
                        _statusButton(r, 'reviewing', 'مراجعة'),
                        _statusButton(r, 'resolved', 'حل'),
                        _statusButton(r, 'dismissed', 'رفض'),
                      ]),
                    ]),
                  );
                }),
              const SizedBox(height: 22),
              const Text('آخر تسجيلات الدخول', textDirection: TextDirection.rtl,
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              ...data.logins.map((row) => ListTile(
                dense: true,
                leading: const Icon(Icons.login_rounded, color: HamsatColors.gold),
                title: Text((row['display_name'] ?? 'عضو').toString(),
                  style: const TextStyle(color: Color(0xFFF4E7CC))),
                subtitle: Text('ID ${row['public_id']} • ${_date(row['signed_in_at']?.toString())}',
                  style: const TextStyle(color: Colors.white54, fontSize: 10)),
              )),
            ],
          );
        },
      ),
    ),
  );

  Widget _statusButton(Map<String, dynamic> report, String status, String label) =>
    OutlinedButton(
      onPressed: report['status'] == status ? null : () => _setReportStatus(
        (report['id'] as num).toInt(), status),
      child: Text(label),
    );

  String _date(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class _AdminData {
  const _AdminData({required this.reports, required this.logins});
  final List<Map<String, dynamic>> reports, logins;
}
