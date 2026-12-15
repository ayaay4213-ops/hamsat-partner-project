import 'dart:math';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class StaffToolsScreen extends StatefulWidget {
  const StaffToolsScreen({super.key});
  @override
  State<StaffToolsScreen> createState() => _StaffToolsScreenState();
}

class _StaffToolsScreenState extends State<StaffToolsScreen> {
  final _client = HamsatSupabase.client;
  final _search = TextEditingController();
  List<Map<String, dynamic>> _rooms = [];
  List<Map<String, dynamic>> _users = [];
  List<Map<String, dynamic>> _momentReports = [];
  List<Map<String, dynamic>> _commentReports = [];
  List<Map<String, dynamic>> _catalogItems = [];
  final _grantPublicId = TextEditingController();
  String? _selectedCatalogItem;
  final Map<String, List<Map<String, dynamic>>> _rosters = {};
  Set<String> _permissions = {};
  bool _active = false;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    _grantPublicId.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final role = await _client
          .from('staff_roles')
          .select('permissions,allowed_catalog_items,active')
          .eq('user_id', userId)
          .maybeSingle();
      if (role == null || role['active'] != true)
        throw const AuthException('لا توجد صلاحيات مشرف مفعّلة لهذا الحساب.');
      final permissions = (role['permissions'] as List? ?? const [])
          .cast<String>()
          .toSet();
      final allowedItems = (role['allowed_catalog_items'] as List? ?? const [])
          .map((v) => v.toString())
          .toList();
      final results = await Future.wait([
        permissions.contains('room_moderation')
            ? _client
                  .from('rooms')
                  .select('id,public_id,title,topic')
                  .order('created_at', ascending: false)
                  .limit(100)
            : Future.value(<Map<String, dynamic>>[]),
        permissions.contains('moment_moderation')
            ? _client
                  .from('moment_reports')
                  .select('*')
                  .order('created_at', ascending: false)
                  .limit(100)
            : Future.value(<Map<String, dynamic>>[]),
        permissions.contains('moment_moderation')
            ? _client
                  .from('moment_comment_reports')
                  .select('*')
                  .order('created_at', ascending: false)
                  .limit(100)
            : Future.value(<Map<String, dynamic>>[]),
        permissions.contains('catalog_grant') && allowedItems.isNotEmpty
            ? _client
                  .from('shop_items')
                  .select('id,name,item_type,image_url,animation_url')
                  .inFilter('id', allowedItems)
            : Future.value(<Map<String, dynamic>>[]),
      ]);
      final rooms = results[0] as List;
      final momentReports = results[1] as List;
      final commentReports = results[2] as List;
      final catalogItems = results[3] as List;
      if (mounted)
        setState(() {
          _permissions = permissions;
          _active = true;
          _rooms = rooms.cast<Map<String, dynamic>>();
          _momentReports = momentReports.cast<Map<String, dynamic>>();
          _commentReports = commentReports.cast<Map<String, dynamic>>();
          _catalogItems = catalogItems.cast<Map<String, dynamic>>();
          if (_selectedCatalogItem == null ||
              !_catalogItems.any(
                (item) => item['id'].toString() == _selectedCatalogItem,
              )) {
            _selectedCatalogItem = _catalogItems.isEmpty
                ? null
                : _catalogItems.first['id'].toString();
          }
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

  Future<void> _loadRoster(String roomId) async {
    try {
      final response = await _client.functions.invoke(
        'admin-room-moderation',
        body: {'action': 'list', 'room_id': roomId},
      );
      final data = response.data;
      if (data is! Map || data['success'] != true)
        throw AuthException(
          (data is Map ? data['error'] : null)?.toString() ??
              'تعذر تحميل أعضاء الغرفة.',
        );
      if (mounted)
        setState(
          () => _rosters[roomId] = (data['members'] as List)
              .cast<Map<String, dynamic>>(),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _moderate(String action, String roomId, String userId) async {
    if (_busy) return;
    if (action == 'kick') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('طرد العضو؟'),
          content: const Text('سيتم فصله من الغرفة وإزالة عضويته ومقعده.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('طرد'),
            ),
          ],
        ),
      );
      if (yes != true) return;
    }
    setState(() => _busy = true);
    try {
      final response = await _client.functions.invoke(
        'admin-room-moderation',
        body: {'action': action, 'room_id': roomId, 'participant_id': userId},
      );
      final data = response.data;
      if (data is Map && data['success'] != true)
        throw AuthException(data['error']?.toString() ?? 'تعذر تنفيذ الإجراء.');
      await _loadRoster(roomId);
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'kick'
                  ? 'تم طرد العضو.'
                  : action == 'mute'
                  ? 'تم كتم المايك.'
                  : 'تم إرسال طلب إلغاء الكتم.',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateMomentReport(
    Map<String, dynamic> report,
    String status,
  ) async {
    if (_busy || !_permissions.contains('moment_moderation')) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'staff_update_moment_report',
        params: {'p_report_id': report['id'], 'p_status': status},
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setMomentVisibility(
    Map<String, dynamic> report,
    bool hidden,
  ) async {
    if (_busy || !_permissions.contains('moment_moderation')) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(hidden ? 'إخفاء اللحظة؟' : 'إظهار اللحظة؟'),
        content: Text(
          hidden
              ? 'لن تظهر هذه اللحظة للأعضاء بعد الإخفاء.'
              : 'ستعود اللحظة للظهور للأعضاء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'staff_set_moment_visibility',
        params: {'p_moment_id': report['moment_id'], 'p_hidden': hidden},
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _updateCommentReport(
    Map<String, dynamic> report,
    String status,
  ) async {
    if (_busy || !_permissions.contains('moment_moderation')) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'staff_update_moment_comment_report',
        params: {'p_report_id': report['id'], 'p_status': status},
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _deleteMomentComment(Map<String, dynamic> report) async {
    if (_busy || !_permissions.contains('moment_moderation')) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف التعليق؟'),
        content: const Text('سيتم حذف التعليق المخالف.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      await _client.rpc(
        'staff_delete_moment_comment',
        params: {'p_comment_id': report['comment_id']},
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _requestUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _grantCatalogItem() async {
    if (_busy ||
        !_permissions.contains('catalog_grant') ||
        _selectedCatalogItem == null)
      return;
    final raw = _grantPublicId.text.trim().toUpperCase().replaceFirst(
      RegExp(r'^HAMSAT-?'),
      '',
    );
    final publicId = int.tryParse(raw);
    if (publicId == null || publicId < 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('أدخلي HAMSAT ID صحيحًا.')));
      return;
    }
    final item = _catalogItems.firstWhere(
      (row) => row['id'].toString() == _selectedCatalogItem,
    );
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إهداء عنصر'),
        content: Text(
          'إضافة ${item['name']} إلى حقيبة HAMSAT-${raw.padLeft(6, '0')} دون خصم Coins؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد الإهداء'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      final result = await _client.rpc(
        'admin_grant_shop_item',
        params: {
          'p_public_id': publicId,
          'p_item_id': _selectedCatalogItem,
          'p_request_id': _requestUuid(),
          'p_reason': 'Staff catalog grant',
        },
      );
      if (result is Map && result['success'] == false) {
        throw AuthException(
          result['error']?.toString() ?? 'لم يؤكد الخادم الإهداء.',
        );
      }
      _grantPublicId.clear();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال العنصر إلى الحقيبة.')),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _searchUsers() async {
    if (!_permissions.contains('user_ban') || _busy) return;
    setState(() => _busy = true);
    try {
      final response = await _client.functions.invoke(
        'admin-user-directory',
        body: {'search': _search.text.trim(), 'offset': 0, 'limit': 50},
      );
      final data = response.data;
      if (data is! Map || data['users'] is! List)
        throw AuthException(
          (data is Map ? data['error'] : null)?.toString() ??
              'تعذر تحميل دليل الأعضاء.',
        );
      if (mounted)
        setState(
          () => _users = (data['users'] as List).cast<Map<String, dynamic>>(),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleBan(Map<String, dynamic> user) async {
    if (_busy || !_permissions.contains('user_ban') || user['role'] == 'admin')
      return;
    final reason = TextEditingController();
    final banned = user['is_banned'] == true;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(banned ? 'رفع الحظر؟' : 'حظر العضو؟'),
        content: TextField(
          controller: reason,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'سبب الإجراء'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(banned ? 'رفع الحظر' : 'حظر'),
          ),
        ],
      ),
    );
    final reasonText = reason.text.trim();
    reason.dispose();
    if (yes != true) return;
    setState(() => _busy = true);
    try {
      final response = await _client.functions.invoke(
        'admin-user-moderate',
        body: {'user_id': user['id'], 'banned': !banned, 'reason': reasonText},
      );
      final data = response.data;
      if (data is Map && data['success'] != true)
        throw AuthException(
          data['error']?.toString() ?? 'لم يؤكد الخادم الإجراء.',
        );
      if (mounted)
        setState(
          () => _users = _users
              .map(
                (row) => row['id'] == user['id']
                    ? {...row, 'is_banned': !banned}
                    : row,
              )
              .toList(),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('أدوات المشرف'),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_error!, textAlign: TextAlign.center),
            ),
          )
        : !_active
        ? const Center(child: Text('حساب المشرف غير مفعّل.'))
        : ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Card(
                color: HamsatApp.surface,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'صلاحيات حسابك',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: _permissions
                            .map(
                              (p) => Chip(
                                label: Text(switch (p) {
                                  'room_moderation' => 'إدارة الغرف',
                                  'user_ban' => 'حظر الأعضاء',
                                  'report_review' => 'مراجعة البلاغات',
                                  'moment_moderation' => 'إدارة اللحظات',
                                  'catalog_grant' => 'إهداء عناصر',
                                  _ => p,
                                }),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              if (_permissions.contains('room_moderation')) ...[
                const SizedBox(height: 18),
                const Text(
                  'إدارة الغرف',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                for (final room in _rooms)
                  Builder(
                    builder: (context) {
                      final id = room['id'].toString();
                      final roster = _rosters[id];
                      return Card(
                        color: HamsatApp.surface,
                        child: Column(
                          children: [
                            ListTile(
                              title: Text(room['title']?.toString() ?? 'غرفة'),
                              subtitle: Text(
                                'ROOM-' +
                                    (room['public_id'] ?? '')
                                        .toString()
                                        .padLeft(6, '0'),
                              ),
                              trailing: IconButton(
                                onPressed: () {
                                  if (roster == null) {
                                    _loadRoster(id);
                                  } else {
                                    setState(() => _rosters.remove(id));
                                  }
                                },
                                icon: Icon(
                                  roster == null
                                      ? Icons.expand_more
                                      : Icons.expand_less,
                                ),
                              ),
                            ),
                            if (roster != null)
                              for (final member in roster) ...[
                                ListTile(
                                  dense: true,
                                  title: Text(
                                    (member['profile']
                                                as Map<
                                                  String,
                                                  dynamic
                                                >?)?['display_name']
                                            ?.toString() ??
                                        'عضو',
                                  ),
                                  subtitle: Text(
                                    'HAMSAT-' +
                                        (((member['profile']
                                                        as Map<
                                                          String,
                                                          dynamic
                                                        >?)?['public_id'] ??
                                                    '')
                                                .toString())
                                            .padLeft(6, '0') +
                                        (member['seat_no'] == null
                                            ? ' · مستمع'
                                            : ' · المايك ' +
                                                  member['seat_no'].toString()),
                                  ),
                                  trailing: member['is_room_owner'] == true
                                      ? const Text('مالكة الغرفة')
                                      : Wrap(
                                          children: [
                                            IconButton(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _moderate(
                                                      member['muted'] == true
                                                          ? 'unmute'
                                                          : 'mute',
                                                      id,
                                                      member['user_id']
                                                          .toString(),
                                                    ),
                                              icon: Icon(
                                                member['muted'] == true
                                                    ? Icons.mic
                                                    : Icons.mic_off,
                                                color: HamsatApp.gold,
                                              ),
                                            ),
                                            IconButton(
                                              onPressed: _busy
                                                  ? null
                                                  : () => _moderate(
                                                      'kick',
                                                      id,
                                                      member['user_id']
                                                          .toString(),
                                                    ),
                                              icon: const Icon(
                                                Icons.person_remove_alt_1,
                                                color: Colors.redAccent,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ],
                          ],
                        ),
                      );
                    },
                  ),
              ],
              if (_permissions.contains('moment_moderation')) ...[
                const SizedBox(height: 18),
                const Text(
                  'مراجعة بلاغات اللحظات',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                if (_momentReports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لا توجد بلاغات لحظات.'),
                  )
                else
                  ..._momentReports.map(
                    (report) => Card(
                      color: HamsatApp.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'بلاغ لحظة #${report['id']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('المنشور: ${report['moment_id']}'),
                            Text(
                              (report['reason'] ?? '').toString(),
                              style: const TextStyle(color: HamsatApp.gold),
                            ),
                            Text(
                              (report['details'] ?? '').toString(),
                              style: const TextStyle(color: Colors.white60),
                            ),
                            Text(
                              'الحالة: ${report['status']}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white54,
                              ),
                            ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateMomentReport(
                                          report,
                                          'reviewing',
                                        ),
                                  child: const Text('قيد المراجعة'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateMomentReport(
                                          report,
                                          'resolved',
                                        ),
                                  child: const Text('تم الحل'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateMomentReport(
                                          report,
                                          'dismissed',
                                        ),
                                  child: const Text('إغلاق'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                            _setMomentVisibility(report, true),
                                  child: const Text('إخفاء المنشور'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () =>
                                            _setMomentVisibility(report, false),
                                  child: const Text('إظهار المنشور'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                const Text(
                  'بلاغات التعليقات',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                if (_commentReports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لا توجد بلاغات تعليقات.'),
                  )
                else
                  ..._commentReports.map(
                    (report) => Card(
                      color: HamsatApp.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'بلاغ تعليق #${report['id']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'صاحب التعليق: ${report['reported_user_id'] ?? ''} · التعليق: ${report['comment_id'] ?? ''}',
                            ),
                            Text(
                              (report['reason'] ?? '').toString(),
                              style: const TextStyle(color: HamsatApp.gold),
                            ),
                            Text(
                              (report['details'] ?? '').toString(),
                              style: const TextStyle(color: Colors.white60),
                            ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateCommentReport(
                                          report,
                                          'reviewing',
                                        ),
                                  child: const Text('قيد المراجعة'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateCommentReport(
                                          report,
                                          'resolved',
                                        ),
                                  child: const Text('تم الحل'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _updateCommentReport(
                                          report,
                                          'dismissed',
                                        ),
                                  child: const Text('إغلاق'),
                                ),
                                TextButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _deleteMomentComment(report),
                                  child: const Text('حذف التعليق'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
              if (_permissions.contains('user_ban')) ...[
                const SizedBox(height: 18),
                const Text(
                  'حظر الأعضاء',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        decoration: const InputDecoration(
                          labelText: 'الاسم أو HAMSAT ID',
                        ),
                        onSubmitted: (_) => _searchUsers(),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: _busy ? null : _searchUsers,
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
                for (final user in _users)
                  Card(
                    color: HamsatApp.surface,
                    child: ListTile(
                      title: Text(
                        user['display_name']?.toString() ??
                            user['handle']?.toString() ??
                            'عضو',
                      ),
                      subtitle: Text(
                        'HAMSAT-' +
                            (user['public_id'] ?? '').toString().padLeft(
                              6,
                              '0',
                            ) +
                            ' · ' +
                            (user['is_banned'] == true ? 'محظور' : 'نشط'),
                      ),
                      trailing: user['role'] == 'admin'
                          ? const Text('ADMIN')
                          : IconButton(
                              onPressed: _busy ? null : () => _toggleBan(user),
                              icon: Icon(
                                user['is_banned'] == true
                                    ? Icons.lock_open
                                    : Icons.block,
                                color: user['is_banned'] == true
                                    ? Colors.greenAccent
                                    : Colors.redAccent,
                              ),
                            ),
                    ),
                  ),
              ],
              if (_permissions.contains('catalog_grant')) ...[
                const SizedBox(height: 18),
                const Text(
                  'إهداء العناصر المصرّح بها',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                if (_catalogItems.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لم يخصص لك Super Admin عناصر للإهداء بعد.'),
                  )
                else ...[
                  TextField(
                    controller: _grantPublicId,
                    keyboardType: TextInputType.number,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'HAMSAT ID للمستلم',
                      hintText: 'مثال: 123456',
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _selectedCatalogItem,
                    decoration: const InputDecoration(
                      labelText: 'العنصر المسموح',
                    ),
                    items: _catalogItems
                        .map(
                          (item) => DropdownMenuItem(
                            value: item['id'].toString(),
                            child: Text(
                              '${item['name']} · ${item['item_type']}',
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: _busy
                        ? null
                        : (value) =>
                              setState(() => _selectedCatalogItem = value),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _busy ? null : _grantCatalogItem,
                    icon: const Icon(Icons.card_giftcard),
                    label: const Text('إرسال إلى الحقيبة'),
                  ),
                ],
              ],
              if (_permissions.contains('report_review') ||
                  _permissions.contains('catalog_grant')) ...[
                const SizedBox(height: 18),
                Card(
                  color: HamsatApp.surface,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'صلاحية مراجعة البلاغات العامة تبقى ضمن لوحة Super Admin حتى يثبت عقدها الخاص بالمشرفين. إهداء الكتالوج متاح فقط للعناصر التي خصصها Super Admin لهذا الحساب، والخادم يتحقق من القائمة المسموح بها.',
                      style: TextStyle(color: Colors.white60, fontSize: 12),
                    ),
                  ),
                ),
              ],
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(
                    child: CircularProgressIndicator(color: HamsatApp.gold),
                  ),
                ),
            ],
          ),
  );
}
