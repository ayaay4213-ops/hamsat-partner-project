import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import 'hamsat_host_withdrawal_screen.dart';

class HamsatWalletScreen extends StatefulWidget {
  const HamsatWalletScreen({super.key});
  @override
  State<HamsatWalletScreen> createState() => _HamsatWalletScreenState();
}

class _HamsatWalletScreenState extends State<HamsatWalletScreen> {
  late Future<_WalletData> _data;
  RealtimeChannel? _walletChannel;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
    final userId = HamsatSupabase.client.auth.currentUser?.id;
    if (userId != null) {
      _walletChannel = HamsatSupabase.client.channel('flutter-wallet-$userId')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'wallets',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all, schema: 'public', table: 'wallet_transactions',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'user_id', value: userId),
          callback: (_) { if (mounted) _refresh(); },
        )
        ..subscribe();
    }
  }

  Future<_WalletData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final wallet = await client.from('wallets').select('balance,daily_claimed_at')
      .eq('user_id', user.id).maybeSingle();
    List<Map<String, dynamic>> rows = [];
    String? transactionsError;
    int diamondBalance = 0;
    String? diamondLedgerError;
    try {
      rows = List<Map<String, dynamic>>.from(await client
        .from('wallet_transactions')
        .select('id,amount,transaction_type,label,created_at')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(100));
    } catch (error) {
      // Keep the wallet balance visible if transaction history is temporarily unavailable.
      transactionsError = error.toString();
    }
    try {
      final diamondRows = await client
          .from('host_diamond_ledger')
          .select('diamonds')
          .eq('host_user_id', user.id);
      diamondBalance = diamondRows.fold<int>(
        0,
        (total, row) => total + ((row['diamonds'] as num?)?.toInt() ?? 0),
      );
    } catch (error) {
      diamondLedgerError = error.toString();
    }
    final claimedAt = DateTime.tryParse(wallet?['daily_claimed_at']?.toString() ?? '')?.toUtc();
    final now = DateTime.now().toUtc();
    final nextDailyAt = claimedAt?.add(const Duration(hours: 24));
    final claimedRecently = nextDailyAt != null && now.isBefore(nextDailyAt);
    return _WalletData(
      balance: (wallet?['balance'] as num?)?.toInt() ?? 0,
      claimedRecently: claimedRecently,
      nextDailyAt: nextDailyAt,
      transactions: rows,
      transactionsError: transactionsError,
      diamondBalance: diamondBalance,
      diamondLedgerError: diamondLedgerError,
    );
  }

  @override
  void dispose() {
    final channel = _walletChannel;
    if (channel != null) HamsatSupabase.client.removeChannel(channel);
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _claimDaily() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      final balance = await HamsatSupabase.client.rpc('claim_daily_reward');
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم استلام المكافأة اليومية. رصيدك الآن: $balance')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('المحفظة والسجل'),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_WalletData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل المحفظة\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final data = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF1761B0), Color(0xFF062B68)],
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: HamsatColors.gold, width: 1.2),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          HamsatSvgIcon(name: 'coins', size: 20),
                          SizedBox(width: 7),
                          Text('عملة', style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF071D3B),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: HamsatColors.gold.withValues(alpha: .45)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.diamond_rounded, color: Color(0xFF9EDBFF), size: 20),
                          SizedBox(width: 7),
                          Text('ألماس', style: TextStyle(
                            color: Colors.white70, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0B3970), Color(0xFF062B55), Color(0xFF03172B)],
                    begin: Alignment.topRight, end: Alignment.bottomLeft,
                  ),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .35)),
                ),
                child: Column(children: [
                  const HamsatSvgIcon(name: 'coins', size: 34),
                  const SizedBox(height: 9),
                  const Text('رصيدي', style: TextStyle(color: Color(0xFFDCEBFF), fontSize: 16, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 5),
                  Text(data.balance.toString(), style: const TextStyle(
                    color: HamsatColors.gold, fontSize: 30, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  const Text('عملة همسات', style: TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: HamsatColors.gold.withValues(alpha: .28),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.diamond_outlined,
                      color: HamsatColors.gold,
                      size: 30,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            'الماسات المستحقة',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(
                              color: Color(0xFFFFFFFF),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            data.diamondLedgerError == null
                                ? data.diamondBalance.toString()
                                : 'تعذر تحميل دفتر الماسات',
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              color: HamsatColors.gold,
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 3),
                          const Text(
                            'تُحتسب بعد اعتماد تسوية الهدايا المدفوعة؛ وليست رصيد Coins.',
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: data.claimedRecently || _claiming ? null : _claimDaily,
                icon: _claiming
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const HamsatSvgIcon(name: 'gift', size: 22),
                label: Text(data.claimedRecently ? 'المكافأة التالية بعد ${_remaining(data.nextDailyAt!)}' : 'استلام المكافأة اليومية (+20)'),
                style: FilledButton.styleFrom(
                  backgroundColor: HamsatColors.gold,
                  foregroundColor: const Color(0xFF171109),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const HamsatHostWithdrawalScreen(),
                )),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('سحب الماسات (قيد التجهيز)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: HamsatColors.gold,
                  side: BorderSide(color: HamsatColors.gold.withValues(alpha: .45)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
              const SizedBox(height: 22),
              if (data.transactionsError != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 10),
                  decoration: BoxDecoration(color: const Color(0xFF39251A), borderRadius: BorderRadius.circular(12)),
                  child: const Text(
                    'الرصيد متاح، لكن تعذر تحميل سجل الحركات حالياً. لم نغيّر صلاحيات قاعدة البيانات.',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(color: Color(0xFFFFD7A8), fontSize: 12),
                  ),
                ),
              const Text('آخر الحركات', textDirection: TextDirection.rtl,
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 9),
              if (data.transactions.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('لا توجد حركات مالية بعد', style: TextStyle(color: Colors.white54))),
                )
              else
                ...data.transactions.map((tx) {
                  final amount = (tx['amount'] as num?)?.toInt() ?? 0;
                  final positive = amount >= 0;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: HamsatColors.surface,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: HamsatColors.gold.withValues(alpha: .12)),
                    ),
                    child: ListTile(
                      leading: Icon(positive ? Icons.add_circle_outline : Icons.remove_circle_outline,
                        color: positive ? Colors.greenAccent : Colors.orangeAccent),
                      title: Text((tx['label'] ?? tx['transaction_type'] ?? 'حركة رصيد').toString(),
                        style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 13)),
                      subtitle: Text(_date(tx['created_at']?.toString()),
                        style: const TextStyle(color: Colors.white38, fontSize: 10)),
                      trailing: Text('${positive ? '+' : ''}$amount',
                        style: TextStyle(color: positive ? Colors.greenAccent : Colors.orangeAccent,
                          fontWeight: FontWeight.w800)),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    ),
  );

  String _remaining(DateTime next) {
    final difference = next.difference(DateTime.now().toUtc());
    if (difference.isNegative) return 'الآن';
    final hours = difference.inHours;
    final minutes = difference.inMinutes.remainder(60);
    return hours > 0 ? '${hours}س ${minutes}د' : '${minutes}د';
  }

  String _date(String? value) {
    final date = DateTime.tryParse(value ?? '')?.toLocal();
    if (date == null) return '';
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}  ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

class _WalletData {
  const _WalletData({
    required this.balance,
    required this.claimedRecently,
    required this.nextDailyAt,
    required this.transactions,
    required this.transactionsError,
    required this.diamondBalance,
    required this.diamondLedgerError,
  });
  final int balance;
  final bool claimedRecently;
  final DateTime? nextDailyAt;
  final List<Map<String, dynamic>> transactions;
  final String? transactionsError;
  final int diamondBalance;
  final String? diamondLedgerError;
}
