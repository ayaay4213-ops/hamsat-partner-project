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
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final rows = await _client.from('agency_members')
        .select('agency_id,member_role,status,agencies(id,name,agency_type,status,commission_percent,agent_commission_percent)')
        .eq('user_id', userId).eq('status', 'active');
      if (mounted) setState(() { _agencies = rows.map((r) {
        final agency = r['agencies'] as Map<String, dynamic>? ?? {};
        return {...agency, 'agency_id': r['agency_id'], 'member_role': r['member_role']};
      }).toList(); _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الوكالات')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
      : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('إعادة المحاولة'))]))
      : RefreshIndicator(onRefresh: _load, child: _agencies.isEmpty
        ? ListView(children: const [SizedBox(height: 180), Center(child: Text('لا يوجد حسابك ضمن وكالة نشطة حاليًا.'))])
        : ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: _agencies.length,
          itemBuilder: (context, index) {
            final agency = _agencies[index];
            return Card(color: HamsatApp.surface, child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.business_outlined, color: HamsatApp.gold)),
              title: Text(agency['name']?.toString() ?? 'وكالة'),
              subtitle: Text('${agency['agency_type'] ?? ''} · ${agency['member_role'] ?? ''} · ${agency['status'] ?? ''}'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AgencyDetailsScreen(agency: agency))),
            ));
          },
        )),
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
  num _agentBalance = 0;
  num? _agencyBalance;
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final agencyId = widget.agency['agency_id'].toString();
      final role = widget.agency['member_role']?.toString();
      final canViewAgency = role == 'owner' || role == 'manager';
      final results = await Future.wait([
        _client.from('agency_members').select('user_id,member_role,status,joined_at').eq('agency_id', agencyId).order('joined_at'),
        _client.from('agency_recharges').select('id,coins,price_dzd,total_commission_dzd,agent_commission_dzd,agency_commission_dzd,payment_method,created_at').eq('agency_id', agencyId).order('created_at', ascending: false).limit(50),
        _client.from('agent_commission_wallets').select('balance_dzd').eq('user_id', _client.auth.currentUser!.id).maybeSingle(),
        if (canViewAgency) _client.from('agency_wallets').select('balance_dzd').eq('agency_id', agencyId).maybeSingle() else Future.value(null),
      ]);
      final memberRows = (results[0] as List).cast<Map<String, dynamic>>();
      final ids = memberRows.map((m) => m['user_id'].toString()).toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : await _client.from('profiles').select('id,public_id,display_name,handle').inFilter('id', ids);
      final byId = {for (final p in profiles) p['id'].toString(): p};
      if (mounted) setState(() {
        _members = memberRows.map((m) => {...m, 'profile': byId[m['user_id'].toString()]}).toList();
        _recharges = (results[1] as List).cast<Map<String, dynamic>>();
        _agentBalance = ((results[2] as Map<String, dynamic>?)?['balance_dzd'] as num?) ?? 0;
        _agencyBalance = ((results[3] as Map<String, dynamic>?)?['balance_dzd'] as num?);
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.agency['name']?.toString() ?? 'الوكالة')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
      : _error != null ? Center(child: Text(_error!, textAlign: TextAlign.center))
      : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            _BalanceCard(label: 'عمولة حسابك', value: '$_agentBalance دج'),
            if (_agencyBalance != null) _BalanceCard(label: 'رصيد الوكالة', value: '$_agencyBalance دج'),
          ]),
          const SizedBox(height: 22),
          const Text('الأعضاء', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ..._members.map((m) {
            final profile = m['profile'] as Map<String, dynamic>? ?? {};
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(profile['display_name']?.toString() ?? 'عضو'),
              subtitle: Text('HAMSAT-${(profile['public_id'] ?? '').toString().padLeft(6, '0')} · ${m['member_role']} · ${m['status']}'),
            );
          }),
          const SizedBox(height: 20),
          const Text('آخر عمليات الشحن', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          if (_recharges.isEmpty) const Padding(padding: EdgeInsets.all(16), child: Text('لا توجد عمليات مسجلة.'))
          else ..._recharges.map((r) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${r['coins']} Coins'),
            subtitle: Text('${r['payment_method'] ?? ''} · ${r['created_at'] ?? ''}', style: const TextStyle(fontSize: 10)),
            trailing: Text('${r['price_dzd']} دج'),
          )),
          const Padding(padding: EdgeInsets.only(top: 18), child: Text('هذه الشاشة تعرض البيانات المسموح بها حسب صلاحية عضويتك فقط. عمليات الشحن والإدارة ستُفعّل بعد اختبار الصلاحيات ومسارات الاعتماد.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 11))),
        ])),
  );
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: HamsatApp.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: HamsatApp.gold.withValues(alpha: .2))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      const SizedBox(height: 6),
      Text(value, style: const TextStyle(color: HamsatApp.gold, fontWeight: FontWeight.bold, fontSize: 18)),
    ]),
  );
}
