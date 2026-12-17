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

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_AdminData> _load() async {
    final client = HamsatSupabase.client;
    final allowed = await client.rpc('is_admin') == true;
    if (!allowed) throw Exception('هذه الصفحة مخصصة للسوبر أدمن فقط.');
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
          backgroundColor: const Color(0xFF211A12),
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
              dropdownColor: const Color(0xFF211A12),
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
      backgroundColor: HamsatColors.background,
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
                  color: const Color(0xFF211A12),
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
                    decoration: BoxDecoration(color: const Color(0xFF211A12),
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
