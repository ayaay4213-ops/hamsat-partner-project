import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _client = HamsatSupabase.client;
  bool _checking = true;
  bool _authorized = false;
  bool _loading = true;
  String? _error;
  Map<String, int> _stats = {};
  List<Map<String, dynamic>> _reports = [];
  List<Map<String, dynamic>> _momentReports = [];
  List<Map<String, dynamic>> _momentCommentReports = [];
  List<Map<String, dynamic>> _rooms = [];
  List<Map<String, dynamic>> _staff = [];
  Map<String, int> _roomPresence = {};
  final Set<String> _openRoomIds = {};
  final Map<String, List<Map<String, dynamic>>> _roomMembers = {};
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _users = [];
  final _userSearch = TextEditingController();
  bool _searchingUsers = false;
  final _publicId = TextEditingController();
  String? _selectedItem;
  bool _granting = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  @override
  void dispose() {
    _publicId.dispose();
    _userSearch.dispose();
    super.dispose();
  }

  String _uuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = Uint8List.fromList(
      bytes,
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _boot() async {
    try {
      final value = await _client.rpc('is_admin');
      if (mounted)
        setState(() {
          _authorized = value == true;
          _checking = false;
        });
      if (value == true) await _load();
    } catch (error) {
      if (mounted)
        setState(() {
          _checking = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final counts = await Future.wait([
        _client.from('profiles').select('id').limit(10000),
        _client.from('rooms').select('id').limit(10000),
        _client.from('gifts').select('id').limit(10000),
        _client.from('shop_items').select('id').limit(10000),
      ]);
      final reports = await _client
          .from('user_reports')
          .select('id,subject_user_id,room_id,reason,details,status,created_at')
          .inFilter('status', ['open', 'reviewing'])
          .order('created_at', ascending: false)
          .limit(50);
      final rooms = await _client
          .from('rooms')
          .select('id,public_id,title,topic,owner_id,created_at')
          .order('created_at', ascending: false)
          .limit(100);
      final staff = await _client
          .from('staff_roles')
          .select('user_id,permissions,allowed_catalog_items,active,updated_at')
          .order('updated_at', ascending: false);
      final staffIds = staff.map((row) => row['user_id'].toString()).toList();
      final staffProfiles = staffIds.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('profiles')
                    .select('id,public_id,display_name,handle,avatar_url')
                    .inFilter('id', staffIds))
                .cast<Map<String, dynamic>>();
      final staffById = {
        for (final row in staffProfiles) row['id'].toString(): row,
      };
      final staffRows = staff
          .map(
            (row) => {...row, 'profile': staffById[row['user_id'].toString()]},
          )
          .toList();
      List<Map<String, dynamic>> presence = [];
      try {
        presence = (await _client.rpc('get_public_room_presence') as List)
            .cast<Map<String, dynamic>>();
      } catch (_) {}
      final items = await _client
          .from('shop_items')
          .select('id,name,item_type,duration_days,image_url,animation_url')
          .or(
            'active.eq.true,and(item_type.eq.entrance,animation_url.not.is.null)',
          )
          .order('item_type')
          .order('name');
      final momentReports = await _client
          .from('moment_reports')
          .select('*')
          .order('created_at', ascending: false)
          .limit(100);
      final commentReports = await _client
          .from('moment_comment_reports')
          .select('*')
          .order('created_at', ascending: false)
          .limit(100);
      final ids = reports
          .map((r) => r['subject_user_id'])
          .whereType<String>()
          .toSet()
          .toList();
      final profiles = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : await _client
                .from('profiles')
                .select('id,public_id,display_name,handle')
                .inFilter('id', ids);
      final byId = {for (final p in profiles) p['id'].toString(): p};
      if (mounted)
        setState(() {
          _stats = {
            'members': counts[0].length,
            'rooms': counts[1].length,
            'gifts': counts[2].length,
            'items': counts[3].length,
          };
          _reports = reports
              .map(
                (r) => {
                  ...r,
                  'profile': byId[r['subject_user_id']?.toString()],
                },
              )
              .toList();
          _rooms = rooms.cast<Map<String, dynamic>>();
          _staff = staffRows;
          _roomPresence = {
            for (final row in presence)
              row['room_id'].toString():
                  (row['active_count'] as num?)?.toInt() ?? 0,
          };
          _momentReports = momentReports.cast<Map<String, dynamic>>();
          _momentCommentReports = commentReports.cast<Map<String, dynamic>>();
          _items = items.cast<Map<String, dynamic>>();
          _selectedItem = _items.isEmpty ? null : _items.first['id'].toString();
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

  Future<void> _grantItem() async {
    final digits = _publicId.text.trim().toUpperCase().replaceFirst(
      RegExp(r'^HAMSAT-?'),
      '',
    );
    final publicId = int.tryParse(digits);
    if (publicId == null || publicId < 1 || _selectedItem == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخلي HAMSAT ID واختاري العنصر.')),
      );
      return;
    }
    final item = _items.firstWhere((x) => x['id'].toString() == _selectedItem);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إهداء إداري'),
        content: Text(
          'إضافة ${item['name']} إلى حقيبة HAMSAT-${digits.padLeft(6, '0')} دون خصم Coins؟',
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
    if (confirm != true) return;
    setState(() => _granting = true);
    try {
      final result = await _client.rpc(
        'admin_grant_shop_item',
        params: {
          'p_public_id': publicId,
          'p_item_id': _selectedItem,
          'p_request_id': _uuid(),
          'p_reason': 'Native Super Admin grant',
        },
      );
      if (result is Map && result['success'] != true)
        throw const AuthException('لم يؤكد الخادم إتمام الإهداء.');
      _publicId.clear();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تمت إضافة العنصر إلى حقيبة العضو.')),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _granting = false);
    }
  }

  Future<void> _searchUsers() async {
    if (!_authorized || _searchingUsers) return;
    setState(() => _searchingUsers = true);
    try {
      final response = await _client.functions.invoke(
        'admin-user-directory',
        body: {'search': _userSearch.text.trim(), 'offset': 0, 'limit': 50},
      );
      final data = response.data;
      if (data is! Map || data['users'] is! List) {
        throw AuthException(
          (data is Map ? data['error'] : null)?.toString() ??
              'تعذر تحميل دليل الأعضاء.',
        );
      }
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
      if (mounted) setState(() => _searchingUsers = false);
    }
  }

  Future<void> _moderateUser(Map<String, dynamic> user, bool banned) async {
    final reason = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(banned ? 'حظر العضو؟' : 'رفع الحظر؟'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              (user['display_name'] ?? user['handle'] ?? 'عضو').toString() +
                  ' · HAMSAT-' +
                  (user['public_id'] ?? '').toString().padLeft(6, '0'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reason,
              maxLength: 300,
              decoration: const InputDecoration(labelText: 'سبب الإجراء'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(banned ? 'تأكيد الحظر' : 'رفع الحظر'),
          ),
        ],
      ),
    );
    final reasonText = reason.text.trim();
    reason.dispose();
    if (confirmed != true) return;
    try {
      final response = await _client.functions.invoke(
        'admin-user-moderate',
        body: {'user_id': user['id'], 'banned': banned, 'reason': reasonText},
      );
      final data = response.data;
      if (data is Map && data['success'] != true) {
        throw AuthException(
          data['error']?.toString() ?? 'لم يؤكد الخادم الإجراء.',
        );
      }
      final warning = data is Map ? data['warning']?.toString() : null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (banned ? 'تم حظر العضو.' : 'تم رفع الحظر.') +
                  ((warning ?? '').isNotEmpty ? ' تنبيه: ' + warning! : ''),
            ),
          ),
        );
      }
      await _searchUsers();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  static const _staffPermissions = <String, String>{
    'room_moderation': 'إدارة الغرف والكتم والطرد',
    'report_review': 'مراجعة البلاغات',
    'catalog_grant': 'إهداء عناصر الكتالوج المحددة',
    'user_ban': 'حظر ورفع حظر الأعضاء',
    'moment_moderation': 'إدارة اللحظات والتعليقات',
  };
  static const _staffCatalog = <String, String>{
    'profile_ref_01_royal_gold_crown': 'إطار التاج الذهبي',
    'profile_orig_08_black_gold_royal': 'الإطار الملكي الأسود والذهبي',
    'profile_ref_08_black_gold_rose': 'إطار الورود الذهبية',
    'profile_ref_06_emerald_celestial_moon': 'إطار الزمرد والقمر',
    'profile_orig_07_ice_snowflake': 'إطار الثلج',
    'entrance_elegance': 'دخولية الأناقة',
    'entrance_pride': 'دخولية الفخر',
    'entrance_sparkling': 'دخولية البريق',
    'entrance_warrior': 'دخولية المحارب',
  };

  Future<void> _editStaff([Map<String, dynamic>? existing]) async {
    final idController = TextEditingController(
      text:
          (existing?['profile'] as Map<String, dynamic>?)?['public_id']
              ?.toString() ??
          '',
    );
    final selected = <String>{
      ...(existing?['permissions'] as List? ?? const []).cast<String>(),
    };
    final catalog = <String>{
      ...(existing?['allowed_catalog_items'] as List? ?? const [])
          .cast<String>(),
    };
    var active = existing?['active'] != false;
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(existing == null ? 'إضافة مشرف' : 'تعديل صلاحيات المشرف'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: idController,
                    enabled: existing == null,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'HAMSAT ID للمشرف',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      'الصلاحيات',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  for (final entry in _staffPermissions.entries)
                    CheckboxListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.value),
                      value: selected.contains(entry.key),
                      onChanged: (value) => refresh(() {
                        if (value == true) {
                          selected.add(entry.key);
                        } else {
                          selected.remove(entry.key);
                          if (entry.key == 'catalog_grant') catalog.clear();
                        }
                      }),
                    ),
                  if (selected.contains('catalog_grant')) ...[
                    const Divider(),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        'العناصر المسموح بإهدائها',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    for (final entry in _staffCatalog.entries)
                      CheckboxListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.value),
                        value: catalog.contains(entry.key),
                        onChanged: (value) => refresh(() {
                          if (value == true) {
                            catalog.add(entry.key);
                          } else {
                            catalog.remove(entry.key);
                          }
                        }),
                      ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تفعيل حساب المشرف'),
                    value: active,
                    onChanged: (value) => refresh(() => active = value),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final id = int.tryParse(idController.text.trim());
                if ((existing == null && (id == null || id <= 0)) ||
                    (selected.contains('catalog_grant') && catalog.isEmpty))
                  return;
                Navigator.pop(dialog, {
                  'public_id': idController.text.trim(),
                  'permissions': selected.toList(),
                  'catalog': catalog.toList(),
                  'active': active,
                });
              },
              child: const Text('حفظ الصلاحيات'),
            ),
          ],
        ),
      ),
    );
    idController.dispose();
    if (data == null) return;
    try {
      final publicId = int.tryParse(data['public_id'].toString());
      final target = await _client
          .from('profiles')
          .select('id,role')
          .eq('public_id', publicId!)
          .maybeSingle();
      if (target == null)
        throw const AuthException('لم يتم العثور على حساب بهذا HAMSAT ID.');
      if (target['role'] == 'admin')
        throw const AuthException(
          'لا يمكن تعيين صلاحيات مشرف لحساب Super Admin.',
        );
      await _client.rpc(
        'assign_staff_permissions_v2',
        params: {
          'p_user_id': target['id'],
          'p_permissions': data['permissions'],
          'p_allowed_catalog_items': data['catalog'],
          'p_active': data['active'],
        },
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _loadRoomMembers(String roomId) async {
    try {
      final response = await _client.functions.invoke(
        'admin-room-moderation',
        body: {'action': 'list', 'room_id': roomId},
      );
      final data = response.data;
      if (data is! Map || data['success'] != true || data['members'] is! List) {
        throw AuthException(
          (data is Map ? data['error'] : null)?.toString() ??
              'تعذر تحميل أعضاء الغرفة.',
        );
      }
      if (mounted)
        setState(
          () => _roomMembers[roomId] = (data['members'] as List)
              .cast<Map<String, dynamic>>(),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _moderateRoom(
    String action,
    String roomId,
    String userId,
  ) async {
    if (action == 'kick') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('طرد العضو من الغرفة؟'),
          content: const Text('سيتم فصله من LiveKit وتنظيف مقعده وعضويته.'),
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
    try {
      final response = await _client.functions.invoke(
        'admin-room-moderation',
        body: {'action': action, 'room_id': roomId, 'participant_id': userId},
      );
      final data = response.data;
      if (data is Map && data['success'] != true)
        throw AuthException(data['error']?.toString() ?? 'تعذر تنفيذ الإجراء.');
      final warning = data is Map ? data['warning']?.toString() : null;
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              (action == 'kick'
                      ? 'تم طرد العضو.'
                      : action == 'mute'
                      ? 'تم كتم المايك.'
                      : 'تم إرسال طلب إلغاء الكتم.') +
                  ((warning ?? '').isNotEmpty ? ' ' + warning! : ''),
            ),
          ),
        );
      await _loadRoomMembers(roomId);
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _updateMomentReport(
    Map<String, dynamic> report,
    String status,
  ) async {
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
    }
  }

  Future<void> _setMomentVisibility(
    Map<String, dynamic> report,
    bool hidden,
  ) async {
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
    }
  }

  Future<void> _updateMomentCommentReport(
    Map<String, dynamic> report,
    String status,
  ) async {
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
    }
  }

  Future<void> _deleteMomentComment(Map<String, dynamic> report) async {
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
    }
  }

  Future<void> _updateReport(Map<String, dynamic> report, String status) async {
    try {
      await _client.rpc(
        'admin_update_user_report',
        params: {'p_report_id': report['id'], 'p_status': status},
      );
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
      title: const Text('HAMSAT Super Admin'),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
    ),
    body: _checking
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : !_authorized
        ? const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'هذا القسم متاح لحساب Super Admin المعتمد فقط.',
                textAlign: TextAlign.center,
              ),
            ),
          )
        : _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(child: Text(_error!, textAlign: TextAlign.center))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'نظرة عامة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _AdminStat(label: 'الأعضاء', value: _stats['members'] ?? 0),
                    _AdminStat(label: 'الغرف', value: _stats['rooms'] ?? 0),
                    _AdminStat(label: 'الهدايا', value: _stats['gifts'] ?? 0),
                    _AdminStat(
                      label: 'عناصر المتجر',
                      value: _stats['items'] ?? 0,
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'إهداء عنصر إلى عضو',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _publicId,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'HAMSAT ID',
                    hintText: 'HAMSAT-000123',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedItem,
                  decoration: const InputDecoration(labelText: 'العنصر'),
                  items: _items
                      .map(
                        (item) => DropdownMenuItem(
                          value: item['id'].toString(),
                          child: Text(item['name']?.toString() ?? 'عنصر'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _selectedItem = value),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _granting || _items.isEmpty ? null : _grantItem,
                  child: _granting
                      ? const CircularProgressIndicator()
                      : const Text('إهداء إلى الحقيبة'),
                ),
                const SizedBox(height: 24),
                const Text(
                  'دليل الأعضاء وإدارة الحظر',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _userSearch,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'الاسم أو HAMSAT ID',
                          hintText: 'HAMSAT-000123',
                        ),
                        onSubmitted: (_) => _searchUsers(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _searchingUsers ? null : _searchUsers,
                      icon: _searchingUsers
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search),
                    ),
                  ],
                ),
                if (_users.isNotEmpty)
                  ..._users.map(
                    (user) => Card(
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
                            ? const Text(
                                'ADMIN',
                                style: TextStyle(color: HamsatApp.gold),
                              )
                            : IconButton(
                                tooltip: user['is_banned'] == true
                                    ? 'رفع الحظر'
                                    : 'حظر العضو',
                                onPressed: () => _moderateUser(
                                  user,
                                  user['is_banned'] != true,
                                ),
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
                  ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'إدارة المشرفين والصلاحيات',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () => _editStaff(),
                      icon: const Icon(Icons.person_add_alt_1),
                      label: const Text('إضافة مشرف'),
                    ),
                  ],
                ),
                if (_staff.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لا يوجد مشرفون بصلاحيات محددة.'),
                  )
                else
                  ..._staff.map((staff) {
                    final profile =
                        staff['profile'] as Map<String, dynamic>? ?? {};
                    final permissions =
                        (staff['permissions'] as List? ?? const [])
                            .cast<String>();
                    final items =
                        (staff['allowed_catalog_items'] as List? ?? const [])
                            .cast<String>();
                    return Card(
                      color: HamsatApp.surface,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage:
                              (profile['avatar_url'] ?? '')
                                  .toString()
                                  .isNotEmpty
                              ? NetworkImage(profile['avatar_url'].toString())
                              : null,
                          child:
                              (profile['avatar_url'] ?? '').toString().isEmpty
                              ? const Icon(Icons.shield_outlined)
                              : null,
                        ),
                        title: Text(
                          profile['display_name']?.toString() ?? 'مشرف',
                        ),
                        subtitle: Text(
                          'HAMSAT-' +
                              (profile['public_id'] ?? '').toString().padLeft(
                                6,
                                '0',
                              ) +
                              ' · ' +
                              (staff['active'] == true ? 'نشط' : 'معطل') +
                              ' · ' +
                              permissions
                                  .map((key) => _staffPermissions[key] ?? key)
                                  .join('، ') +
                              (items.isNotEmpty
                                  ? ' · عناصر: ' + items.length.toString()
                                  : ''),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white60,
                          ),
                        ),
                        trailing: IconButton(
                          onPressed: () => _editStaff(staff),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: HamsatApp.gold,
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'إدارة الغرف والأعضاء المتصلين',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      (_rooms.length).toString() + ' غرفة',
                      style: const TextStyle(color: HamsatApp.gold),
                    ),
                  ],
                ),
                if (_rooms.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لا توجد غرف مسجلة.'),
                  )
                else
                  ..._rooms.map((room) {
                    final id = room['id'].toString();
                    final members = _roomMembers[id];
                    final opened = _openRoomIds.contains(id);
                    final count = _roomPresence[id] ?? 0;
                    return Card(
                      color: HamsatApp.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        room['title']?.toString() ??
                                            'غرفة همسات',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        'ROOM-' +
                                            (room['public_id'] ?? '')
                                                .toString()
                                                .padLeft(6, '0') +
                                            ' · ' +
                                            (room['topic'] ?? '').toString(),
                                        style: const TextStyle(
                                          color: Colors.white54,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  count.toString() + ' متصل',
                                  style: const TextStyle(
                                    color: HamsatApp.teal,
                                    fontSize: 12,
                                  ),
                                ),
                                IconButton(
                                  onPressed: () async {
                                    setState(() {
                                      if (opened) {
                                        _openRoomIds.remove(id);
                                      } else {
                                        _openRoomIds.add(id);
                                      }
                                    });
                                    if (!opened) await _loadRoomMembers(id);
                                  },
                                  icon: Icon(
                                    opened
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                  ),
                                ),
                              ],
                            ),
                            if (opened) ...[
                              if (members == null)
                                const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              else if (members.isEmpty)
                                const Text(
                                  'لا يوجد أعضاء نشطون حاليًا.',
                                  style: TextStyle(color: Colors.white54),
                                )
                              else
                                ...members.map((member) {
                                  final profile =
                                      member['profile']
                                          as Map<String, dynamic>? ??
                                      {};
                                  final owner = member['is_room_owner'] == true;
                                  final muted = member['muted'] == true;
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      profile['display_name']?.toString() ??
                                          'عضو',
                                    ),
                                    subtitle: Text(
                                      'HAMSAT-' +
                                          (profile['public_id'] ?? '')
                                              .toString()
                                              .padLeft(6, '0') +
                                          (member['seat_no'] == null
                                              ? ' · مستمع'
                                              : ' · المايك ' +
                                                    member['seat_no']
                                                        .toString()) +
                                          (muted ? ' · مكتوم' : ''),
                                    ),
                                    trailing: owner
                                        ? const Text(
                                            'مضيفة الغرفة',
                                            style: TextStyle(
                                              color: HamsatApp.gold,
                                              fontSize: 10,
                                            ),
                                          )
                                        : Wrap(
                                            children: [
                                              IconButton(
                                                tooltip: muted
                                                    ? 'إلغاء الكتم'
                                                    : 'كتم المايك',
                                                onPressed: () => _moderateRoom(
                                                  muted ? 'unmute' : 'mute',
                                                  id,
                                                  member['user_id'].toString(),
                                                ),
                                                icon: Icon(
                                                  muted
                                                      ? Icons.mic
                                                      : Icons.mic_off,
                                                  color: HamsatApp.gold,
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: 'طرد',
                                                onPressed: () => _moderateRoom(
                                                  'kick',
                                                  id,
                                                  member['user_id'].toString(),
                                                ),
                                                icon: const Icon(
                                                  Icons.person_remove_alt_1,
                                                  color: Colors.redAccent,
                                                ),
                                              ),
                                            ],
                                          ),
                                  );
                                }),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 24),
                const Text(
                  'بلاغات اللحظات',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                              'بلاغ لحظة #' + report['id'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'المنشور: ' +
                                  report['moment_id'].toString() +
                                  ' · صاحب المنشور: ' +
                                  (report['reported_user_id'] ?? '').toString(),
                            ),
                            Text(
                              (report['reason'] ?? '').toString(),
                              style: const TextStyle(color: HamsatApp.gold),
                            ),
                            Text(
                              (report['details'] ?? '').toString(),
                              style: const TextStyle(color: Colors.white60),
                            ),
                            Text(
                              'الحالة: ' + (report['status'] ?? '').toString(),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white54,
                              ),
                            ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      _updateMomentReport(report, 'reviewing'),
                                  child: const Text('قيد المراجعة'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _updateMomentReport(report, 'resolved'),
                                  child: const Text('تم الحل'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _updateMomentReport(report, 'dismissed'),
                                  child: const Text('إغلاق'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _setMomentVisibility(report, true),
                                  child: const Text('إخفاء المنشور'),
                                ),
                                TextButton(
                                  onPressed: () =>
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
                const SizedBox(height: 18),
                const Text(
                  'بلاغات تعليقات اللحظات',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (_momentCommentReports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('لا توجد بلاغات تعليقات.'),
                  )
                else
                  ..._momentCommentReports.map(
                    (report) => Card(
                      color: HamsatApp.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'بلاغ تعليق #' + report['id'].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'صاحب التعليق: ' +
                                  (report['reported_user_id'] ?? '')
                                      .toString() +
                                  ' · التعليق: ' +
                                  (report['comment_id'] ?? '').toString(),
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
                                  onPressed: () => _updateMomentCommentReport(
                                    report,
                                    'reviewing',
                                  ),
                                  child: const Text('قيد المراجعة'),
                                ),
                                TextButton(
                                  onPressed: () => _updateMomentCommentReport(
                                    report,
                                    'resolved',
                                  ),
                                  child: const Text('تم الحل'),
                                ),
                                TextButton(
                                  onPressed: () => _updateMomentCommentReport(
                                    report,
                                    'dismissed',
                                  ),
                                  child: const Text('إغلاق'),
                                ),
                                TextButton(
                                  onPressed: () => _deleteMomentComment(report),
                                  child: const Text('حذف التعليق'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                const Text(
                  'البلاغات المفتوحة',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (_reports.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('لا توجد بلاغات مفتوحة.'),
                  )
                else
                  ..._reports.map((report) {
                    final profile = report['profile'] as Map<String, dynamic>?;
                    return Card(
                      color: HamsatApp.surface,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              profile?['display_name']?.toString() ??
                                  (report['room_id'] != null
                                      ? 'بلاغ عن غرفة'
                                      : 'بلاغ عن عضو'),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              report['reason']?.toString() ?? '',
                              style: const TextStyle(color: HamsatApp.gold),
                            ),
                            Text(
                              report['details']?.toString() ?? '',
                              style: const TextStyle(color: Colors.white70),
                            ),
                            Text(
                              'الحالة: ${report['status']}',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                            ),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: () =>
                                      _updateReport(report, 'reviewing'),
                                  child: const Text('قيد المراجعة'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _updateReport(report, 'resolved'),
                                  child: const Text('تم الحل'),
                                ),
                                TextButton(
                                  onPressed: () =>
                                      _updateReport(report, 'dismissed'),
                                  child: const Text('رفض البلاغ'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Text(
                    'الإدارة المتقدمة للمستخدمين والغرف والوكلاء والموظفين والبلاغات الخاصة باللحظات ستُنقل في دفعة مستقلة بعد تدقيق صلاحيات كل إجراء.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
  );
}

class _AdminStat extends StatelessWidget {
  const _AdminStat({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Container(
    width: 145,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 5),
        Text(
          value.toString(),
          style: const TextStyle(
            color: HamsatApp.gold,
            fontWeight: FontWeight.bold,
            fontSize: 23,
          ),
        ),
      ],
    ),
  );
}
