import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class AgenciesScreen extends StatefulWidget {
  const AgenciesScreen({super.key});
  @override
  State<AgenciesScreen> createState() => _AgenciesScreenState();
}

class _AgenciesScreenState extends State<AgenciesScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _agencies = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final rows = await _client
          .from('agency_members')
          .select(
            'agency_id,member_role,status,agencies(id,name,agency_type,status,commission_percent,agent_commission_percent)',
          )
          .eq('user_id', userId)
          .eq('status', 'active');
      if (mounted)
        setState(() {
          _agencies = rows.map((r) {
            final agency = r['agencies'] as Map<String, dynamic>? ?? {};
            return {
              ...agency,
              'agency_id': r['agency_id'],
              'member_role': r['member_role'],
            };
          }).toList();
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
    appBar: AppBar(title: const Text('الوكالات')),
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
                  child: const Text('إعادة المحاولة'),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _agencies.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 180),
                      Center(
                        child: Text('لا يوجد حسابك ضمن وكالة نشطة حاليًا.'),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _agencies.length,
                    itemBuilder: (context, index) {
                      final agency = _agencies[index];
                      return Card(
                        color: HamsatApp.surface,
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(
                              Icons.business_outlined,
                              color: HamsatApp.gold,
                            ),
                          ),
                          title: Text(agency['name']?.toString() ?? 'وكالة'),
                          subtitle: Text(
                            '${agency['agency_type'] ?? ''} · ${agency['member_role'] ?? ''} · ${agency['status'] ?? ''}',
                          ),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  AgencyDetailsScreen(agency: agency),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
  );
}

class AgencyDetailsScreen extends StatefulWidget {
  const AgencyDetailsScreen({super.key, required this.agency});
  final Map<String, dynamic> agency;
  @override
  State<AgencyDetailsScreen> createState() => _AgencyDetailsScreenState();
}

class _AgencyDetailsScreenState extends State<AgencyDetailsScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _recharges = [];
  List<Map<String, dynamic>> _packages = [];
  List<Map<String, dynamic>> _hostStats = [];
  bool _working = false;
  num _agentBalance = 0;
  num? _agencyBalance;
  bool _loading = true;
  String? _error;

  bool get _canManage =>
      ['owner', 'manager'].contains(widget.agency['member_role']);
  bool get _canRecharge =>
      ['owner', 'manager', 'agent'].contains(widget.agency['member_role']) &&
      ['recharge', 'both'].contains(widget.agency['agency_type']);
  bool get _hasHosts =>
      ['hosts', 'both'].contains(widget.agency['agency_type']);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final agencyId = widget.agency['agency_id'].toString();
      final role = widget.agency['member_role']?.toString();
      final canViewAgency = role == 'owner' || role == 'manager';
      final userId = _client.auth.currentUser!.id;
      final results = await Future.wait<dynamic>([
        _client
            .from('agent_commission_wallets')
            .select('balance_dzd')
            .eq('user_id', userId)
            .maybeSingle()
            .then((value) => value),
        if (canViewAgency)
          _client
              .from('agency_wallets')
              .select('balance_dzd')
              .eq('agency_id', agencyId)
              .maybeSingle()
              .then((value) => value)
        else
          Future.value(null),
        if (_canManage)
          _client
              .from('agency_members')
              .select('user_id,member_role,status,joined_at')
              .eq('agency_id', agencyId)
              .order('joined_at')
              .then((value) => value)
        else
          Future.value(<Map<String, dynamic>>[]),
        if (_canRecharge)
          _client
              .from('agency_recharges')
              .select(
                'id,agent_id,target_user_id,coins,price_dzd,total_commission_dzd,agent_commission_dzd,agency_commission_dzd,payment_method,payment_reference,created_at',
              )
              .eq('agency_id', agencyId)
              .order('created_at', ascending: false)
              .limit(50)
              .then((value) => value)
        else
          Future.value(<Map<String, dynamic>>[]),
        if (_canRecharge)
          _client
              .from('topup_packages')
              .select('id,name,coins,price_dzd,sort_order')
              .eq('active', true)
              .order('sort_order')
              .then((value) => value)
        else
          Future.value(<Map<String, dynamic>>[]),
        if (_hasHosts)
          _client
              .from('agency_host_daily_stats')
              .select('host_id,live_seconds,gift_coins,session_count,stat_date')
              .eq('agency_id', agencyId)
              .order('stat_date', ascending: false)
              .limit(120)
              .then((value) => value)
        else
          Future.value(<Map<String, dynamic>>[]),
      ]);
      final memberRows = (results[2] as List).cast<Map<String, dynamic>>();
      final rechargeRows = (results[3] as List).cast<Map<String, dynamic>>();
      final hostRows = (results[5] as List).cast<Map<String, dynamic>>();
      final ids = <String>{
        ...memberRows.map((m) => m['user_id'].toString()),
        ...rechargeRows.expand(
          (r) => [r['agent_id'].toString(), r['target_user_id'].toString()],
        ),
        ...hostRows.map((r) => r['host_id'].toString()),
      }.where((id) => id != 'null').toSet().toList();
      final profiles = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('profiles')
                    .select('id,public_id,display_name,handle')
                    .inFilter('id', ids))
                .cast<Map<String, dynamic>>();
      final byId = {for (final p in profiles) p['id'].toString(): p};
      if (mounted)
        setState(() {
          _members = memberRows
              .map((m) => {...m, 'profile': byId[m['user_id'].toString()]})
              .toList();
          _recharges = rechargeRows
              .map(
                (r) => {...r, 'target': byId[r['target_user_id'].toString()]},
              )
              .toList();
          _packages = (results[4] as List).cast<Map<String, dynamic>>();
          _hostStats = hostRows
              .map((r) => {...r, 'profile': byId[r['host_id'].toString()]})
              .toList();
          _agentBalance =
              (results[0] as Map<String, dynamic>?)?['balance_dzd'] as num? ??
              0;
          _agencyBalance =
              (results[1] as Map<String, dynamic>?)?['balance_dzd'] as num?;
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

  Future<void> _recharge() async {
    if (!_canRecharge || _packages.isEmpty || _working) return;
    final publicId = TextEditingController(),
        payment = TextEditingController(),
        receipt = TextEditingController();
    var packageId = _packages.first['id'].toString();
    final data = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('شحن لاعب عبر الوكالة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: publicId,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'المعرّف العام للاعب',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: packageId,
                  decoration: const InputDecoration(labelText: 'باقة الشحن'),
                  items: _packages
                      .map(
                        (p) => DropdownMenuItem(
                          value: p['id'].toString(),
                          child: Text(
                            p['name'].toString() +
                                ' · ' +
                                p['coins'].toString() +
                                ' Coins · ' +
                                p['price_dzd'].toString() +
                                ' دج',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => refresh(() => packageId = v ?? packageId),
                ),
                TextField(
                  controller: payment,
                  decoration: const InputDecoration(
                    labelText: 'طريقة استلام الدفع',
                  ),
                ),
                TextField(
                  controller: receipt,
                  decoration: const InputDecoration(
                    labelText: 'رقم/مرجع الإيصال',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'لا تؤكد العملية إلا بعد استلام المبلغ فعليًا.',
                  style: TextStyle(fontSize: 11, color: Colors.white54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (publicId.text.trim().isNotEmpty &&
                    payment.text.trim().isNotEmpty &&
                    receipt.text.trim().length >= 4) {
                  Navigator.pop(dialog, {
                    'id': publicId.text.trim(),
                    'package': packageId,
                    'payment': payment.text.trim(),
                    'receipt': receipt.text.trim(),
                  });
                }
              },
              child: const Text('تأكيد الشحن'),
            ),
          ],
        ),
      ),
    );
    publicId.dispose();
    payment.dispose();
    receipt.dispose();
    if (data == null) return;
    setState(() => _working = true);
    try {
      final id = int.tryParse(data['id']!);
      if (id == null || id <= 0)
        throw const AuthException('المعرّف العام غير صحيح.');
      final result = await _client.rpc(
        'agent_recharge_user',
        params: {
          'p_agency_id': widget.agency['agency_id'],
          'p_target_public_id': id,
          'p_package_id': data['package'],
          'p_payment_method': data['payment'],
          'p_payment_reference': data['receipt'],
        },
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم تنفيذ الشحن: ' +
                  (result is Map ? (result['coins'] ?? '').toString() : '') +
                  ' Coins',
            ),
          ),
        );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _addMember() async {
    if (!_canManage || _working) return;
    final idController = TextEditingController();
    var role = 'agent';
    final data = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: const Text('إضافة عضو للوكالة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'المعرّف العام'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'الدور'),
                items: const [
                  DropdownMenuItem(value: 'agent', child: Text('وكيل شحن')),
                  DropdownMenuItem(value: 'host', child: Text('مضيف')),
                  DropdownMenuItem(value: 'support', child: Text('دعم')),
                  DropdownMenuItem(value: 'manager', child: Text('مدير')),
                ],
                onChanged: (v) => refresh(() => role = v ?? role),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                if (idController.text.trim().isNotEmpty)
                  Navigator.pop(dialog, {
                    'id': idController.text.trim(),
                    'role': role,
                  });
              },
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );
    idController.dispose();
    if (data == null) return;
    setState(() => _working = true);
    try {
      final id = int.tryParse(data['id']!);
      if (id == null || id <= 0)
        throw const AuthException('المعرّف العام غير صحيح.');
      await _client.rpc(
        'agency_add_member',
        params: {
          'p_agency_id': widget.agency['agency_id'],
          'p_member_public_id': id,
          'p_role': data['role'],
        },
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _removeMember(Map<String, dynamic> member) async {
    if (!_canManage || member['member_role'] == 'owner' || _working) return;
    final profile = member['profile'] as Map<String, dynamic>? ?? {};
    final id = int.tryParse(profile['public_id']?.toString() ?? '');
    if (id == null) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إزالة العضو؟'),
        content: Text(
          'إزالة ' +
              (profile['display_name']?.toString() ?? 'هذا العضو') +
              ' من الوكالة؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    setState(() => _working = true);
    try {
      await _client.rpc(
        'agency_remove_member',
        params: {
          'p_agency_id': widget.agency['agency_id'],
          'p_member_public_id': id,
        },
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.agency['name']?.toString() ?? 'الوكالة')),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(child: Text(_error!, textAlign: TextAlign.center))
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _BalanceCard(
                      label: 'عمولة حسابك',
                      value: '$_agentBalance دج',
                    ),
                    if (_agencyBalance != null)
                      _BalanceCard(
                        label: 'رصيد الوكالة',
                        value: '$_agencyBalance دج',
                      ),
                  ],
                ),
                if (_canRecharge) ...[
                  const SizedBox(height: 18),
                  Card(
                    color: HamsatApp.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'شحن لاعب عبر الوكالة',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _packages.length.toString() + ' باقات شحن متاحة',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: _working || _packages.isEmpty
                                ? null
                                : _recharge,
                            icon: const Icon(
                              Icons.account_balance_wallet_outlined,
                            ),
                            label: const Text('بدء عملية شحن'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (_canManage) ...[
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'أعضاء الوكالة',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _working ? null : _addMember,
                        icon: const Icon(Icons.person_add_alt_1),
                        label: const Text('إضافة'),
                      ),
                    ],
                  ),
                  ..._members.map((m) {
                    final profile = m['profile'] as Map<String, dynamic>? ?? {};
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text(profile['display_name']?.toString() ?? 'عضو'),
                      subtitle: Text(
                        'HAMSAT-' +
                            (profile['public_id'] ?? '').toString().padLeft(
                              6,
                              '0',
                            ) +
                            ' · ' +
                            (m['member_role'] ?? '').toString() +
                            ' · ' +
                            (m['status'] ?? '').toString(),
                      ),
                      trailing: m['member_role'] == 'owner'
                          ? null
                          : IconButton(
                              onPressed: _working
                                  ? null
                                  : () => _removeMember(m),
                              icon: const Icon(
                                Icons.person_remove_alt_1,
                                color: Colors.redAccent,
                              ),
                            ),
                    );
                  }),
                ],
                if (_canRecharge) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'آخر عمليات الشحن',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  if (_recharges.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('لا توجد عمليات مسجلة.'),
                    )
                  else
                    ..._recharges.map((r) {
                      final target = r['target'] as Map<String, dynamic>? ?? {};
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text((r['coins'] ?? 0).toString() + ' Coins'),
                        subtitle: Text(
                          'اللاعب #' +
                              (target['public_id'] ?? '—').toString() +
                              ' · ' +
                              (r['payment_method'] ?? '').toString() +
                              '\\nعمولة العملية: ' +
                              (r['total_commission_dzd'] ?? 0).toString() +
                              ' دج · وكيل: ' +
                              (r['agent_commission_dzd'] ?? 0).toString() +
                              ' · وكالة: ' +
                              (r['agency_commission_dzd'] ?? 0).toString(),
                          style: const TextStyle(fontSize: 10),
                        ),
                        trailing: Text(
                          (r['price_dzd'] ?? 0).toString() + ' دج',
                        ),
                      );
                    }),
                ],
                if (_hasHosts) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'أداء المضيفين',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  ..._hostStats.map((row) {
                    final profile =
                        row['profile'] as Map<String, dynamic>? ?? {};
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        profile['display_name']?.toString() ?? 'مضيف',
                      ),
                      subtitle: Text(
                        ((row['live_seconds'] ?? 0) as num).toString() +
                            ' ثانية بث · ' +
                            (row['session_count'] ?? 0).toString() +
                            ' جلسات',
                      ),
                      trailing: Text(
                        (row['gift_coins'] ?? 0).toString() + ' Coins',
                      ),
                    );
                  }),
                ],
                if (_working)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(color: HamsatApp.gold),
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.only(top: 18),
                  child: Text(
                    'تُعرض البيانات والإجراءات حسب صلاحيات عضويتك. لا تؤكد الشحن إلا بعد استلام الدفع فعليًا.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HamsatApp.gold.withValues(alpha: .2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: HamsatApp.gold,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ],
    ),
  );
}
