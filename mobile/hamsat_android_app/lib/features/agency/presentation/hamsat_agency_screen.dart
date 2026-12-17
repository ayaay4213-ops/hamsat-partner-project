import 'package:flutter/material.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatAgencyScreen extends StatefulWidget {
  const HamsatAgencyScreen({super.key});
  @override
  State<HamsatAgencyScreen> createState() => _HamsatAgencyScreenState();
}

class _HamsatAgencyScreenState extends State<HamsatAgencyScreen> {
  late Future<_AgencyData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_AgencyData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final memberships = List<Map<String, dynamic>>.from(await client
      .from('agency_members')
      .select('agency_id,member_role,status,joined_at')
      .eq('user_id', user.id)
      .eq('status', 'active'));
    if (memberships.isEmpty) return const _AgencyData(agencies: [], recharges: []);
    final ids = memberships.map((m) => m['agency_id'].toString()).toList();
    final agencies = List<Map<String, dynamic>>.from(await client
      .from('agencies')
      .select('id,name,agency_type,status,commission_percent,agent_commission_percent')
      .inFilter('id', ids));
    final recharges = List<Map<String, dynamic>>.from(await client
      .from('agency_recharges')
      .select('id,agency_id,package_id,coins,price_dzd,total_commission_dzd,agent_commission_dzd,agency_commission_dzd,payment_method,created_at')
      .inFilter('agency_id', ids)
      .order('created_at', ascending: false)
      .limit(100));
    final byId = {for (final a in agencies) a['id'].toString(): a};
    final joined = memberships.map((m) => {
      ...m,
      'agency': byId[m['agency_id'].toString()],
    }).where((m) => m['agency'] != null).toList();
    return _AgencyData(agencies: joined, recharges: recharges);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.background,
      foregroundColor: HamsatColors.gold,
      title: const Text('الوكالات'),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_AgencyData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل بيانات الوكالة\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final data = snapshot.data!;
          if (data.agencies.isEmpty) return ListView(children: const [
            SizedBox(height: 120),
            Icon(Icons.groups_rounded, color: HamsatColors.gold, size: 44),
            SizedBox(height: 14),
            Center(child: Text('لا يوجد انتساب وكالة نشط لهذا الحساب',
              style: TextStyle(color: Color(0xFFF4E7CC)))),
          ]);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('انتساباتك', textDirection: TextDirection.rtl,
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              ...data.agencies.map((membership) {
                final agency = Map<String, dynamic>.from(membership['agency'] as Map);
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF211A12),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(agency['name'].toString(), textDirection: TextDirection.rtl,
                      style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
                    const SizedBox(height: 6),
                    Text('الدور: ${_role(membership['member_role'].toString())}',
                      style: const TextStyle(color: Color(0xFFE9DFC9))),
                    Text('النوع: ${agency['agency_type']} • الحالة: ${agency['status']}',
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    if (membership['member_role'] == 'owner' || membership['member_role'] == 'manager')
                      Text('عمولة الوكالة: ${agency['commission_percent']}% • عمولة الوكيل: ${agency['agent_commission_percent']}%',
                        style: const TextStyle(color: Colors.white60, fontSize: 11)),
                  ]),
                );
              }),
              const SizedBox(height: 12),
              const Text('سجل عمليات الشحن', textDirection: TextDirection.rtl,
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              if (data.recharges.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: Text('لا توجد عمليات شحن مسجلة',
                    style: TextStyle(color: Colors.white54))),
                )
              else
                ...data.recharges.map((row) => Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF211A12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .12)),
                  ),
                  child: ListTile(
                    title: Text('${row['coins']} رصيد', style: const TextStyle(color: Color(0xFFF4E7CC))),
                    subtitle: Text('${row['payment_method']} • ${_date(row['created_at']?.toString())}',
                      style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    trailing: Text('${row['price_dzd']} دج',
                      style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800)),
                  ),
                )),
            ],
          );
        },
      ),
    ),
  );

  String _role(String value) => switch (value) {
    'owner' => 'مالك',
    'manager' => 'مدير',
    'agent' => 'وكيل',
    'host' => 'مضيف',
    _ => value,
  };

  String _date(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}

class _AgencyData {
  const _AgencyData({required this.agencies, required this.recharges});
  final List<Map<String, dynamic>> agencies;
  final List<Map<String, dynamic>> recharges;
}
