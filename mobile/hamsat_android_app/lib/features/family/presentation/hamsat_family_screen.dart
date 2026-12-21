import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatFamilyScreen extends StatefulWidget {
  const HamsatFamilyScreen({super.key});

  @override
  State<HamsatFamilyScreen> createState() => _HamsatFamilyScreenState();
}

class _HamsatFamilyScreenState extends State<HamsatFamilyScreen> {
  Map<String, dynamic>? _family;
  bool _loading = true;
  bool _working = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final result = await HamsatSupabase.client.rpc('get_my_family');
      if (!mounted) return;
      setState(() {
        _family = result == null ? null : Map<String, dynamic>.from(result as Map);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() { _error = _message(error); _loading = false; });
    }
  }

  String _message(Object error) {
    final raw = error is PostgrestException ? error.message : error.toString();
    return raw.replaceFirst('Exception: ', '');
  }

  Future<void> _createFamily() async {
    final name = await _ask('إنشاء عائلة', 'اسم العائلة', 'إنشاء');
    if (name == null || name.trim().isEmpty) return;
    await _run(() async {
      await HamsatSupabase.client.rpc('create_family', params: {'p_name': name.trim()});
      await _load();
    });
  }

  Future<void> _joinFamily() async {
    final code = await _ask('الانضمام إلى عائلة', 'أدخل كود العائلة', 'انضمام');
    if (code == null || code.trim().isEmpty) return;
    await _run(() async {
      await HamsatSupabase.client.rpc(
        'join_family_by_code',
        params: {'p_code': code.trim().toUpperCase()},
      );
      await _load();
    });
  }

  Future<String?> _ask(String title, String hint, String action) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(title, textDirection: TextDirection.rtl,
          style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: controller,
          autofocus: true,
          textDirection: TextDirection.rtl,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(action)),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _working = true);
    try {
      await action();
      if (mounted) _notice('تم تنفيذ العملية بنجاح.');
    } catch (error) {
      if (mounted) _notice(_message(error));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (mounted) _notice('تم نسخ كود العائلة.');
  }

  @override
  Widget build(BuildContext context) {
    final family = _family;
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        title: const Text('العائلة'),
        actions: [
          IconButton(onPressed: _loading ? null : _load,
            tooltip: 'تحديث', icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: HamsatColors.gold))
          : _error != null
              ? _messagePanel(_error!, retry: true)
              : family == null
                  ? _emptyState()
                  : _familyDetails(family),
    );
  }

  Widget _emptyState() => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const SizedBox(height: 34),
      const Icon(Icons.groups_rounded, size: 72, color: HamsatColors.gold),
      const SizedBox(height: 16),
      const Text('عائلتك في همسات', textAlign: TextAlign.center,
        style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 21, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('أنشئ عائلتك واحصل على كود خاص، أو أدخل كود عائلة للانضمام المباشر.',
        textAlign: TextAlign.center, textDirection: TextDirection.rtl,
        style: TextStyle(color: Colors.white60, height: 1.5)),
      const SizedBox(height: 26),
      _actionButton('إنشاء عائلة', Icons.add_circle_outline_rounded, _createFamily),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _working ? null : _joinFamily,
        icon: const Icon(Icons.login_rounded),
        label: const Text('الانضمام بكود العائلة'),
        style: OutlinedButton.styleFrom(
          foregroundColor: HamsatColors.gold,
          side: BorderSide(color: HamsatColors.gold.withValues(alpha: .55)),
          padding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
      if (_working) const Padding(
        padding: EdgeInsets.only(top: 16),
        child: Center(child: CircularProgressIndicator(color: HamsatColors.gold)),
      ),
    ],
  );

  Widget _familyDetails(Map<String, dynamic> family) {
    final code = (family['invite_code'] ?? '').toString();
    final members = List<Map<String, dynamic>>.from(
      (family['members'] as List? ?? []).map((item) => Map<String, dynamic>.from(item as Map)),
    );
    final count = (family['member_count'] as num?)?.toInt() ?? members.length;
    final limit = (family['member_limit'] as num?)?.toInt() ?? 50;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF49351C), Color(0xFF1B150D)],
              begin: Alignment.topRight, end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .35)),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('عائلتك', textDirection: TextDirection.rtl,
              style: TextStyle(color: Colors.white60, fontSize: 12)),
            const SizedBox(height: 5),
            Text((family['name'] ?? 'عائلة همسات').toString(),
              textDirection: TextDirection.rtl,
              style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 15),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('كود الانضمام', style: TextStyle(color: Colors.white60, fontSize: 11)),
                const SizedBox(height: 4),
                Text(code, style: const TextStyle(color: HamsatColors.gold,
                  fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2)),
              ])),
              IconButton.filledTonal(
                onPressed: code.isEmpty ? null : () => _copyCode(code),
                icon: const Icon(Icons.copy_rounded),
                tooltip: 'نسخ الكود',
              ),
            ]),
            const SizedBox(height: 8),
            Text('الأعضاء: $count / $limit',
              style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        const SizedBox(height: 18),
        const Text('أعضاء العائلة', textDirection: TextDirection.rtl,
          style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...members.map(_memberTile),
      ],
    );
  }

  Widget _memberTile(Map<String, dynamic> member) {
    final name = (member['display_name'] ?? 'عضو همسات').toString();
    final id = member['public_id']?.toString();
    final avatar = member['avatar_url']?.toString();
    final owner = member['member_role'] == 'owner';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .16)),
      ),
      child: Row(children: [
        CircleAvatar(
          backgroundColor: const Color(0xFF49351C),
          backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
          child: avatar == null || avatar.isEmpty
              ? const Icon(Icons.person_rounded, color: HamsatColors.gold) : null,
        ),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
          if (id != null) Text('ID: $id',
            style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ])),
        if (owner) const Chip(
          label: Text('القائدة', style: TextStyle(fontSize: 10)),
          visualDensity: VisualDensity.compact,
          side: BorderSide.none,
          backgroundColor: Color(0xFF49351C),
          labelStyle: TextStyle(color: HamsatColors.gold),
        ),
      ]),
    );
  }

  Widget _actionButton(String label, IconData icon, VoidCallback action) => FilledButton.icon(
    onPressed: _working ? null : action,
    icon: Icon(icon),
    label: Text(label),
    style: FilledButton.styleFrom(
      backgroundColor: const Color(0xFF76552A),
      foregroundColor: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 15),
    ),
  );

  Widget _messagePanel(String message, {bool retry = false}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(message, textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70)),
        if (retry) TextButton(onPressed: _load, child: const Text('إعادة المحاولة')),
      ]),
    ),
  );
}
