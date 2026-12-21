import 'package:flutter/material.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatHostWithdrawalScreen extends StatefulWidget {
  const HamsatHostWithdrawalScreen({super.key});
  @override
  State<HamsatHostWithdrawalScreen> createState() => _HamsatHostWithdrawalScreenState();
}

class _HamsatHostWithdrawalScreenState extends State<HamsatHostWithdrawalScreen> {
  bool _loading = true, _saving = false;
  String? _error;
  double _availableUsd = 0;
  List<Map<String, dynamic>> _currencies = [], _methods = [], _requests = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    try {
      final earnings = List<Map<String, dynamic>>.from(await client.from('host_earnings_ledger')
        .select('amount_usd').eq('user_id', user.id).eq('status', 'confirmed'));
      final requests = List<Map<String, dynamic>>.from(await client.from('host_withdrawal_requests')
        .select('id,amount_usd,payout_currency_code,status,requested_at').eq('user_id', user.id)
        .order('requested_at', ascending: false).limit(30));
      final methods = List<Map<String, dynamic>>.from(await client.from('host_payout_methods')
        .select('id,country_code,currency_code,method_type,method_label,account_holder,status,review_note')
        .eq('user_id', user.id).order('created_at', ascending: false));
      final currencies = List<Map<String, dynamic>>.from(await client.from('platform_currencies')
        .select('code,name_en,name_ar,symbol,minor_units').eq('is_active', true)
        .eq('is_fund_or_special', false).order('code'));
      final earned = earnings.fold<double>(0, (sum, row) => sum + ((row['amount_usd'] as num?)?.toDouble() ?? 0));
      final reserved = requests.where((r) => ['pending','reviewing','approved','processing','paid'].contains(r['status']))
        .fold<double>(0, (sum, row) => sum + ((row['amount_usd'] as num?)?.toDouble() ?? 0));
      if (!mounted) return;
      setState(() { _availableUsd = earned - reserved; _methods = methods; _requests = requests; _currencies = currencies; _loading = false; _error = null; });
    } catch (e) { if (mounted) setState(() { _loading = false; _error = e.toString(); }); }
  }

  Future<void> _addMethod() async {
    final country = TextEditingController(), label = TextEditingController(), holder = TextEditingController(), destination = TextEditingController();
    String type = 'bank_transfer', currency = 'USD';
    if (_currencies.isNotEmpty && !_currencies.any((c) => c['code'] == currency)) currency = _currencies.first['code'].toString();
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('إضافة وسيلة استلام', textDirection: TextDirection.rtl, style: TextStyle(color: HamsatColors.gold)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: country, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'رمز الدولة حرفان (مثال DZ)')),
          TextField(controller: label, decoration: const InputDecoration(labelText: 'اسم الوسيلة (مثال حساب بنكي)')),
          TextField(controller: holder, decoration: const InputDecoration(labelText: 'اسم صاحب الحساب')),
          DropdownButtonFormField<String>(value: type, decoration: const InputDecoration(labelText: 'نوع الوسيلة'), items: const [
            DropdownMenuItem(value: 'bank_transfer', child: Text('تحويل بنكي')),
            DropdownMenuItem(value: 'paypal', child: Text('PayPal')),
            DropdownMenuItem(value: 'payoneer', child: Text('Payoneer')),
            DropdownMenuItem(value: 'wise', child: Text('Wise')),
            DropdownMenuItem(value: 'mobile_money', child: Text('محفظة هاتف')),
            DropdownMenuItem(value: 'local_wallet', child: Text('محفظة محلية')),
            DropdownMenuItem(value: 'other', child: Text('أخرى')),
          ], onChanged: (v) => setDialog(() => type = v ?? type)),
          DropdownButtonFormField<String>(value: currency, decoration: const InputDecoration(labelText: 'عملة الاستلام'),
            items: _currencies.map((c) => DropdownMenuItem(value: c['code'].toString(), child: Text('\${c['code']} — \${c['name_en']}'))).toList(),
            onChanged: (v) => setDialog(() => currency = v ?? currency)),
          TextField(controller: destination, decoration: const InputDecoration(labelText: 'بيانات الاستلام (IBAN أو البريد أو رقم المحفظة)'), maxLines: 2),
          const SizedBox(height: 8),
          const Text('لا تدخلي كلمة مرور أو رمز تحقق أو بيانات البطاقة السرية. ستبقى الوسيلة قيد المراجعة قبل استخدامها للسحب.',
            textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white60, fontSize: 11)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ الوسيلة')),
        ],
      ),
    ));
    if (result != true) return;
    if (country.text.trim().length != 2 || label.text.trim().isEmpty || holder.text.trim().isEmpty || destination.text.trim().isEmpty) {
      _message('أكملي رمز الدولة واسم الوسيلة وصاحب الحساب وبيانات الاستلام.'); return;
    }
    setState(() => _saving = true);
    try {
      await HamsatSupabase.client.from('host_payout_methods').insert({
        'country_code': country.text.trim().toUpperCase(), 'currency_code': currency, 'method_type': type,
        'method_label': label.text.trim(), 'account_holder': holder.text.trim(),
        'destination_details': {'destination': destination.text.trim()},
      });
      await _load(); _message('تم حفظ وسيلة الاستلام، وهي الآن بانتظار التوثيق.');
    } catch (e) { _message(e.toString()); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  Future<void> _requestWithdrawal(Map<String, dynamic> method) async {
    final amount = TextEditingController(text: _availableUsd >= 5 ? _availableUsd.toStringAsFixed(2) : '5');
    final result = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      backgroundColor: HamsatColors.surface,
      title: const Text('طلب سحب الأرباح', style: TextStyle(color: HamsatColors.gold)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('الوسيلة: \${method['method_label']} • \${method['currency_code']}', textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white70)),
        TextField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'المبلغ بالدولار الأمريكي (USD)')),
        const SizedBox(height: 8),
        const Text('الحد الأدنى 5 USD. قيمة الاستلام بعملتك تُحدد بعد اعتماد سعر صرف موثوق ومراجعة الطلب.',
          textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white60, fontSize: 11)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('إرسال الطلب')),
      ],
    ));
    if (result != true) return;
    final value = double.tryParse(amount.text.trim().replaceAll(',', '.'));
    if (value == null || value < 5) { _message('الحد الأدنى للسحب 5 دولارات.'); return; }
    setState(() => _saving = true);
    try {
      await HamsatSupabase.client.rpc('request_host_withdrawal', params: {'p_payout_method_id': method['id'], 'p_amount_usd': value});
      await _load(); _message('وصل طلب السحب إلى الإدارة للمراجعة.');
    } catch (e) { _message(e.toString()); }
    finally { if (mounted) setState(() => _saving = false); }
  }

  void _message(String value) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value))); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(backgroundColor: HamsatColors.scaffoldTop, foregroundColor: HamsatColors.gold, title: const Text('أرباح المضيف والسحب')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatColors.gold))
      : _error != null ? Center(child: Text('تعذر تحميل السحب\\n$_error', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)))
      : RefreshIndicator(color: HamsatColors.gold, onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: HamsatColors.surface,
          borderRadius: BorderRadius.circular(18), border: Border.all(color: HamsatColors.gold.withValues(alpha: .3))),
          child: Column(children: [
            const Text('الرصيد القابل للسحب', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 6),
            Text('\${_availableUsd.toStringAsFixed(2)} USD', style: const TextStyle(color: HamsatColors.gold, fontSize: 28, fontWeight: FontWeight.w900)),
            const Text('الحد الأدنى للطلب 5 USD • لا يشمل رصيد الكوينز', style: TextStyle(color: Colors.white54, fontSize: 11)),
          ])),
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(child: Text('وسائل الاستلام', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800))),
          OutlinedButton.icon(onPressed: _saving ? null : _addMethod, icon: const Icon(Icons.add), label: const Text('إضافة وسيلة')),
        ]),
        const SizedBox(height: 8),
        if (_methods.isEmpty) const Text('لم تضيفي وسيلة استلام بعد.', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white54))
        else ..._methods.map((m) => Card(color: HamsatColors.surface, child: ListTile(
          title: Text(m['method_label'].toString(), style: const TextStyle(color: Colors.white)),
          subtitle: Text('\${m['country_code']} • \${m['currency_code']} • \${m['status']}', style: const TextStyle(color: Colors.white60)),
          trailing: m['status'] == 'verified'
            ? FilledButton(onPressed: _saving || _availableUsd < 5 ? null : () => _requestWithdrawal(m), child: const Text('سحب'))
            : const Text('قيد التوثيق', style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
        ))),
        const SizedBox(height: 18),
        const Text('طلبات السحب', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        if (_requests.isEmpty) const Text('لا توجد طلبات سحب.', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white54))
        else ..._requests.map((r) => Card(color: HamsatColors.surface, child: ListTile(
          title: Text('\${r['amount_usd']} USD', style: const TextStyle(color: HamsatColors.gold)),
          subtitle: Text('\${r['payout_currency_code']} • \${r['requested_at']}', style: const TextStyle(color: Colors.white54, fontSize: 10)),
          trailing: Text(r['status'].toString(), style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ))),
        const SizedBox(height: 12),
        const Text('إرسال الطلب ذاتي، أما تحويل المال فينفذ بعد التحقق من الأرباح والهوية ووسيلة الدفع. توفر PayPal وWise وPayoneer والتحويل البنكي يختلف حسب الدولة.',
          textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white38, fontSize: 11)),
      ])),
  );
}
