import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
import '../../services/hamsat_supabase.dart';
import '../../theme/hamsat_original_assets.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  final _client = HamsatSupabase.client;
  bool _loading = true;
  bool _claiming = false;
  String? _error;
  Map<String, dynamic>? _wallet;
  List<Map<String, dynamic>> _transactions = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final results = await Future.wait([
        _client
            .from('wallets')
            .select('balance,daily_claimed_at')
            .eq('user_id', user.id)
            .single(),
        _client
            .from('wallet_transactions')
            .select('id,amount,transaction_type,label,created_at')
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(50),
      ]);
      if (mounted)
        setState(() {
          _wallet = results[0] as Map<String, dynamic>;
          _transactions = (results[1] as List).cast<Map<String, dynamic>>();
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

  Future<void> _claim() async {
    if (_claiming) return;
    setState(() => _claiming = true);
    try {
      await _client.rpc('claim_daily_reward');
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.dailyRewardClaimed),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _claiming = false);
    }
  }

  bool get _dailyAvailable {
    final raw = _wallet?['daily_claimed_at'];
    if (raw == null) return true;
    final claimed = DateTime.tryParse(raw.toString());
    return claimed == null ||
        DateTime.now().toUtc().difference(claimed.toUtc()).inHours >= 24;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context)!.walletTitle)),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(AppLocalizations.of(context)!.walletLoadError),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
                TextButton(
                  onPressed: _load,
                  child: Text(AppLocalizations.of(context)!.retry),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF403019), Color(0xFF1B1711)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: HamsatApp.gold.withValues(alpha: .35),
                    ),
                  ),
                  child: Column(
                    children: [
                      HamsatOriginalAssetImage(
                        path:
                            'assets/me-page/الكوينزات Picsart_26-12-10_10-07-15-879.png',
                        width: 48,
                        height: 48,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        AppLocalizations.of(context)!.coinsBalance,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_wallet?['balance'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: HamsatApp.gold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'عملات افتراضية للاستخدام داخل همسات فقط، ولا قيمة نقدية لها.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _dailyAvailable && !_claiming
                            ? _claim
                            : null,
                        icon: _claiming
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.card_giftcard),
                        label: Text(
                          _dailyAvailable
                              ? AppLocalizations.of(context)!.claimDailyReward
                              : AppLocalizations.of(
                                  context,
                                )!.dailyRewardClaimedToday,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  AppLocalizations.of(context)!.latestTransactions,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                const SizedBox(height: 10),
                if (_transactions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      AppLocalizations.of(context)!.noTransactions,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white54),
                    ),
                  )
                else
                  ..._transactions.map((tx) {
                    final amount = (tx['amount'] as num?) ?? 0;
                    final type = tx['transaction_type']?.toString();
                    final positive = type == 'gift_sent'
                        ? false
                        : type == 'welcome' ||
                              type == 'daily_reward' ||
                              type == 'gift_received' ||
                              amount >= 0;
                    final displayedAmount = amount.abs();
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: positive
                            ? Colors.green.withValues(alpha: .15)
                            : Colors.red.withValues(alpha: .15),
                        child: Icon(
                          positive ? Icons.add : Icons.remove,
                          color: positive
                              ? Colors.greenAccent
                              : Colors.redAccent,
                        ),
                      ),
                      title: Text(
                        tx['label']?.toString() ??
                            AppLocalizations.of(
                              context,
                            )!.walletTransactionFallback,
                      ),
                      subtitle: Text(
                        tx['created_at']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white38,
                        ),
                      ),
                      trailing: Text(
                        '${positive ? '+' : '−'}$displayedAmount',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: positive
                              ? Colors.greenAccent
                              : Colors.redAccent,
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
  );
}

class StoreScreen extends StatefulWidget {
  const StoreScreen({super.key, this.initialTab = 0});
  final int initialTab;
  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  final _client = HamsatSupabase.client;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _inventory = [];
  Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
      final results = await Future.wait([
        _client
            .from('shop_items')
            .select('*')
            .eq('active', true)
            .order('price'),
        _client
            .from('user_inventory')
            .select(
              'item_id,purchased_at,expires_at,shop_items(id,name,item_type,price,rarity,visual_key,image_url,animation_url,description,duration_days)',
            )
            .eq('user_id', user.id)
            .order('purchased_at', ascending: false),
      ]);
      if (mounted)
        setState(() {
          _items = (results[0] as List).cast<Map<String, dynamic>>();
          _inventory = (results[1] as List).cast<Map<String, dynamic>>();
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

  Future<void> _purchase(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    if (_busy.contains(id)) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.confirmPurchase),
        content: Text(
          AppLocalizations.of(context)!.purchasePrompt(
            item['name']?.toString() ??
                AppLocalizations.of(context)!.itemFallback,
            item['price']?.toString() ?? '0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.confirm),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = {..._busy, id});
    try {
      await _client.rpc('purchase_shop_item', params: {'p_item_id': id});
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.purchaseSuccess),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted)
        setState(() {
          _busy = {..._busy}..remove(id);
        });
    }
  }

  Future<void> _equip(Map<String, dynamic> item) async {
    try {
      await _client.rpc('equip_shop_item', params: {'p_item_id': item['id']});
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.itemEquipped)),
        );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _unequip(Map<String, dynamic> item) async {
    final type = item['item_type']?.toString();
    if (type == null || type.isEmpty) return;
    final id = item['id']?.toString() ?? type;
    if (_busy.contains(id)) return;
    setState(() => _busy = {..._busy, id});
    try {
      await _client.rpc('unequip_shop_item', params: {'p_item_type': type});
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.itemUnequipped)),
        );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = {..._busy}..remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(AppLocalizations.of(context)!.storeAndInventory),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(child: Text(_error!, textAlign: TextAlign.center))
        : DefaultTabController(
            length: 2,
            initialIndex: widget.initialTab == 1 ? 1 : 0,
            child: Column(
              children: [
                TabBar(
                  tabs: [
                    Tab(text: AppLocalizations.of(context)!.shopTab),
                    Tab(text: AppLocalizations.of(context)!.inventoryTab),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _items.isEmpty
                            ? Center(
                                child: Text(
                                  AppLocalizations.of(
                                    context,
                                  )!.noAvailableItems,
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: _items.length,
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  final owned = _inventory.any(
                                    (row) =>
                                        row['item_id'].toString() ==
                                        item['id'].toString(),
                                  );
                                  final busy = _busy.contains(
                                    item['id'].toString(),
                                  );
                                  return Card(
                                    color: HamsatApp.surface,
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: const Color(
                                          0x223D9B8E,
                                        ),
                                        backgroundImage:
                                            (item['image_url'] ?? '')
                                                .toString()
                                                .isNotEmpty
                                            ? NetworkImage(
                                                item['image_url'].toString(),
                                              )
                                            : null,
                                        child:
                                            (item['image_url'] ?? '')
                                                .toString()
                                                .isEmpty
                                            ? const Icon(
                                                Icons.auto_awesome,
                                                color: HamsatApp.gold,
                                              )
                                            : null,
                                      ),
                                      title: Text(
                                        item['name']?.toString() ??
                                            AppLocalizations.of(
                                              context,
                                            )!.itemFallback,
                                      ),
                                      subtitle: Text(
                                        '${item['item_type'] ?? 'عنصر'} · ${item['price'] ?? 0} Coins',
                                      ),
                                      trailing: owned
                                          ? Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.owned,
                                              style: TextStyle(
                                                color: HamsatApp.teal,
                                              ),
                                            )
                                          : FilledButton(
                                              onPressed: busy
                                                  ? null
                                                  : () => _purchase(item),
                                              child: busy
                                                  ? const SizedBox(
                                                      width: 16,
                                                      height: 16,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                  : Text(
                                                      AppLocalizations.of(
                                                        context,
                                                      )!.buy,
                                                    ),
                                            ),
                                    ),
                                  );
                                },
                              ),
                      ),
                      RefreshIndicator(
                        onRefresh: _load,
                        child: _inventory.isEmpty
                            ? Center(
                                child: Text(
                                  AppLocalizations.of(
                                    context,
                                  )!.noInventoryItems,
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(12),
                                itemCount: _inventory.length,
                                itemBuilder: (context, index) {
                                  final row = _inventory[index];
                                  final item =
                                      row['shop_items']
                                          as Map<String, dynamic>?;
                                  if (item == null)
                                    return const SizedBox.shrink();
                                  return Card(
                                    color: HamsatApp.surface,
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundImage:
                                            (item['image_url'] ?? '')
                                                .toString()
                                                .isNotEmpty
                                            ? NetworkImage(
                                                item['image_url'].toString(),
                                              )
                                            : null,
                                        child:
                                            (item['image_url'] ?? '')
                                                .toString()
                                                .isEmpty
                                            ? const Icon(
                                                Icons.inventory_2_outlined,
                                              )
                                            : null,
                                      ),
                                      title: Text(
                                        item['name']?.toString() ?? 'عنصر',
                                      ),
                                      subtitle: Text(
                                        item['item_type']?.toString() ?? '',
                                      ),
                                      trailing: Wrap(
                                        children: [
                                          TextButton(
                                            onPressed: () => _equip(item),
                                            child: Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.equip,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: AppLocalizations.of(
                                              context,
                                            )!.unequipTooltip,
                                            onPressed: () => _unequip(item),
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                              color: Colors.white60,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
  );
}
