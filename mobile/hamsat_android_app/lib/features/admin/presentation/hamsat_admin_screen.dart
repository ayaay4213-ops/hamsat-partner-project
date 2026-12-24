import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:postgrest/postgrest.dart' show CountOption;
import '../../../core/widgets/hamsat_svg_icon.dart';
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
  String _activeAdminSection = 'overview';
  final TextEditingController _userSearch = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loadingUsers = false;
  final TextEditingController _roomSearch = TextEditingController();
  Map<String, dynamic>? _selectedRoom;
  List<Map<String, dynamic>> _roomMembers = [];
  bool _loadingRoom = false;
  final TextEditingController _giftPublicId = TextEditingController();
  final TextEditingController _giftReason = TextEditingController();
  List<Map<String, dynamic>> _giftItems = [];
  String? _selectedGiftItemId;
  bool _grantingGift = false;
  bool _loadingGiftItems = false;

  List<Map<String, dynamic>> _adminGifts = [];
  List<Map<String, dynamic>> _adminShopItems = [];
  List<Map<String, dynamic>> _topupPackages = [];
  List<Map<String, dynamic>> _staffRoles = [];
  List<Map<String, dynamic>> _staffCatalog = [];
  final TextEditingController _topupId = TextEditingController();
  final TextEditingController _topupName = TextEditingController();
  final TextEditingController _topupCoins = TextEditingController();
  final TextEditingController _topupPrice = TextEditingController();
  final TextEditingController _topupSort = TextEditingController(text: '0');
  final TextEditingController _staffPublicId = TextEditingController();
  final TextEditingController _agencyName = TextEditingController();
  final TextEditingController _agencyOwnerPublicId = TextEditingController();
  final TextEditingController _agencyCommission = TextEditingController(text: '0');
  final TextEditingController _agencyAgentCommission = TextEditingController(text: '0');
  final TextEditingController _agencyMemberPublicId = TextEditingController();
  String _agencyType = 'recharge';
  String _agencyMemberRole = 'manager';
  String? _selectedAgencyId;
  bool _savingAgency = false;
  bool _savingAgencyMember = false;
  final Set<String> _staffPermissions = {};
  final Set<String> _staffAllowedItems = {};
  bool _topupActive = true;
  bool _staffActive = true;
  bool _savingTopup = false;
  bool _savingStaff = false;
  String? _topupLoadError;
  String? _staffLoadError;
  final Map<String, String> _catalogLoadErrors = {};
  List<Map<String, dynamic>> _momentReports = [];
  bool _momentAutoHideEnabled = true;
  double _momentAutoHideThreshold = 5;
  bool _savingMomentSettings = false;
  List<Map<String, dynamic>> _momentCommentReports = [];
  List<Map<String, dynamic>> _bombLevels = [];
  List<Map<String, dynamic>> _adminGames = [];
  List<Map<String, dynamic>> _adminAgencies = [];
  List<Map<String, dynamic>> _feedbackRows = [];
  List<Map<String, dynamic>> _externalOrders = [];
  List<Map<String, dynamic>> _staffAuditRows = [];
  Map<String, dynamic>? _financeSettings;
  List<Map<String, dynamic>> _financeLedger = [];
  List<Map<String, dynamic>> _financeClosings = [];
  List<Map<String, dynamic>> _hostPayoutMethods = [];
  List<Map<String, dynamic>> _hostWithdrawals = [];
  int _financeCurrencyCount = 0;
  int _financeCountryCount = 0;
  int _financeRateCount = 0;
  List<Map<String, dynamic>> _financeRates = [];
  String? _financeLoadError;
  bool _savingFinanceEntry = false;
  final Map<String, int?> _adminStats = {};


  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  @override
  void dispose() {
    _userSearch.dispose();
    _roomSearch.dispose();
    _giftPublicId.dispose();
    _giftReason.dispose();
    _topupId.dispose();
    _topupName.dispose();
    _topupCoins.dispose();
    _topupPrice.dispose();
    _topupSort.dispose();
    _staffPublicId.dispose();
    _agencyName.dispose();
    _agencyOwnerPublicId.dispose();
    _agencyCommission.dispose();
    _agencyAgentCommission.dispose();
    _agencyMemberPublicId.dispose();
    super.dispose();
  }

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message, textDirection: TextDirection.rtl)),
    );
  }

  Future<void> _loadGiftItems() async {
    if (_loadingGiftItems) return;
    _loadingGiftItems = true;
    try {
      final client = HamsatSupabase.client;
      final activeItems = List<Map<String, dynamic>>.from(
        await client.from('shop_items')
            .select('id,name,item_type,active,duration_days,image_url,animation_url')
            .eq('active', true)
            .neq('item_type', 'entrance'),
      );
      final videoEntrances = List<Map<String, dynamic>>.from(
        await client.from('shop_items')
            .select('id,name,item_type,active,duration_days,image_url,animation_url')
            .eq('item_type', 'entrance')
            .not('animation_url', 'is', null),
      );
      final items = [...activeItems, ...videoEntrances]
        ..sort((a, b) =>
          (a['item_type'] ?? '').toString().compareTo((b['item_type'] ?? '').toString()) != 0
            ? (a['item_type'] ?? '').toString().compareTo((b['item_type'] ?? '').toString())
            : (a['name'] ?? '').toString().compareTo((b['name'] ?? '').toString()));
      if (!mounted) return;
      setState(() {
        _giftItems = items;
        if (!_giftItems.any((item) => item['id'].toString() == _selectedGiftItemId)) {
          _selectedGiftItemId = _giftItems.isEmpty ? null : _giftItems.first['id'].toString();
        }
      });
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحميل كتالوج الإهداء: $error')),
        );
      }
    } finally {
      _loadingGiftItems = false;
    }
  }


  Future<void> _loadAdminCatalog() async {
    final client = HamsatSupabase.client;
    _catalogLoadErrors.clear();
    try {
      _financeSettings = Map<String, dynamic>.from(await client
        .from('platform_finance_settings').select('*').eq('id', 1).single());
      _financeLedger = List<Map<String, dynamic>>.from(await client
        .from('platform_finance_ledger').select('*')
        .order('occurred_at', ascending: false).limit(40));
      _financeClosings = List<Map<String, dynamic>>.from(await client
        .from('platform_finance_monthly_closings').select('*')
        .order('period_start', ascending: false).limit(12));
      final currencyRows = await client.from('platform_currencies').select('code').eq('is_active', true).eq('is_fund_or_special', false);
      final countryRows = await client.from('platform_country_currencies').select('country_code');
      final rateRows = await client.from('platform_currency_rates')
        .select('id,currency_code,base_currency_code,rate,source,effective_at,fetched_at,is_manual')
        .order('fetched_at', ascending: false).limit(12);
      _hostPayoutMethods = List<Map<String, dynamic>>.from(await client.from('host_payout_methods')
        .select('id,user_id,country_code,currency_code,method_type,method_label,account_holder,destination_details,status,review_note')
        .order('created_at', ascending: false).limit(30));
      _hostWithdrawals = List<Map<String, dynamic>>.from(await client.from('host_withdrawal_requests')
        .select('id,user_id,payout_method_id,amount_usd,payout_currency_code,quoted_payout_amount,status,payout_reference,requested_at')
        .order('requested_at', ascending: false).limit(50));
      _financeCurrencyCount = (currencyRows as List).length;
      _financeCountryCount = (countryRows as List).length;
      _financeRates = List<Map<String, dynamic>>.from(rateRows);
      _financeRateCount = _financeRates.length;
      _financeLoadError = null;
    } catch (error) {
      _financeLoadError = error.toString();
      _financeSettings = null;
      _financeLedger = [];
      _financeClosings = [];
      _hostPayoutMethods = [];
      _hostWithdrawals = [];
      _financeCurrencyCount = 0;
      _financeCountryCount = 0;
      _financeRateCount = 0;
      _financeRates = [];
    }
    try {
      _adminGifts = List<Map<String, dynamic>>.from(await client.from('gifts')
        .select('id,name,price,category,active,icon,image_url,animation_url,description').order('price'));
    } catch (error) { _adminGifts = []; _catalogLoadErrors['الهدايا'] = error.toString(); }
    try {
      _adminShopItems = List<Map<String, dynamic>>.from(await client.from('shop_items')
        .select('id,name,item_type,price,active,image_url,animation_url').order('item_type').order('name'));
    } catch (error) { _adminShopItems = []; _catalogLoadErrors['كتالوج المتجر'] = error.toString(); }
    try {
      _topupPackages = List<Map<String, dynamic>>.from(await client.from('topup_packages')
        .select('id,name,coins,price_dzd,sort_order,active').order('sort_order'));
      _topupLoadError = null;
    } catch (error) { _topupPackages = []; _topupLoadError = error.toString(); }
    try {
      _staffRoles = List<Map<String, dynamic>>.from(await client.from('staff_roles')
        .select('user_id,permissions,active,allowed_catalog_items,updated_at').order('updated_at', ascending: false));
      final ids = _staffRoles.map((row) => row['user_id'].toString()).toList();
      if (ids.isNotEmpty) {
        final profiles = List<Map<String, dynamic>>.from(await client.from('profiles')
          .select('id,public_id,display_name,handle,role').inFilter('id', ids));
        final byId = {for (final profile in profiles) profile['id'].toString(): profile};
        _staffRoles = _staffRoles.map((row) => {...row, 'profile': byId[row['user_id'].toString()]}).toList();
      }
      _staffLoadError = null;
    } catch (error) { _staffRoles = []; _staffLoadError = error.toString(); }
    const allowedStaffCatalogIds = <String>{
      'profile_ref_01_royal_gold_crown',
      'profile_orig_08_black_gold_royal',
      'profile_ref_08_black_gold_rose',
      'profile_ref_06_emerald_celestial_moon',
      'profile_orig_07_ice_snowflake',
      'entrance_elegance',
      'entrance_pride',
      'entrance_sparkling',
      'entrance_warrior',
    };
    _staffCatalog = _adminShopItems.where((item) =>
      allowedStaffCatalogIds.contains(item['id'].toString()) &&
      (item['active'] == true ||
        (item['item_type'] == 'entrance' && (item['animation_url'] ?? '').toString().isNotEmpty))).toList();
    try { _bombLevels = List<Map<String, dynamic>>.from(await client.from('room_bomb_levels').select('*').order('level')); } catch (error) { _bombLevels = []; _catalogLoadErrors['مستويات القنبلة'] = error.toString(); }
    try { _adminGames = List<Map<String, dynamic>>.from(await client.from('games').select('id,name,game_type,icon,active,sort_order').order('sort_order')); } catch (error) { _adminGames = []; _catalogLoadErrors['ألعاب الغرف'] = error.toString(); }
    try {
      final agencies = List<Map<String, dynamic>>.from(await client.from('agencies')
        .select('id,name,agency_type,status,commission_percent,agent_commission_percent,owner_id,created_at').order('created_at', ascending: false));
      final ownerIds = agencies.map((row) => row['owner_id'].toString()).toSet().toList();
      final profiles = ownerIds.isEmpty ? <Map<String, dynamic>>[] : List<Map<String, dynamic>>.from(await client.from('profiles')
        .select('id,public_id,display_name,handle').inFilter('id', ownerIds));
      final byId = {for (final p in profiles) p['id'].toString(): p};
      _adminAgencies = agencies.map((row) => {...row, 'owner': byId[row['owner_id'].toString()]}).toList();
      if (!_adminAgencies.any((row) => row['id'].toString() == _selectedAgencyId)) {
        _selectedAgencyId = _adminAgencies.isEmpty ? null : _adminAgencies.first['id'].toString();
      }
    } catch (error) { _adminAgencies = []; _catalogLoadErrors['الوكالات'] = error.toString(); }
    try {
      final feedback = List<Map<String, dynamic>>.from(await client.from('user_feedback').select('id,user_id,feedback_type,body,status,created_at').order('created_at', ascending: false).limit(100));
      final ids = feedback.map((row) => row['user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : List<Map<String, dynamic>>.from(await client.from('profiles').select('id,public_id,display_name').inFilter('id', ids));
      final byId = {for (final p in profiles) p['id'].toString(): p};
      _feedbackRows = feedback.map((row) => {...row, 'profile': byId[row['user_id'].toString()]}).toList();
    } catch (error) { _feedbackRows = []; _catalogLoadErrors['ملاحظات المستخدمين'] = error.toString(); }
    try {
      final orders = List<Map<String, dynamic>>.from(await client.from('external_topup_orders').select('id,user_id,package_id,payment_provider,coins,price_dzd,provider_reference,status,created_at,verified_at').order('created_at', ascending: false).limit(100));
      final ids = orders.map((row) => row['user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : List<Map<String, dynamic>>.from(await client.from('profiles').select('id,public_id,display_name').inFilter('id', ids));
      final byId = {for (final p in profiles) p['id'].toString(): p};
      _externalOrders = orders.map((row) => {...row, 'profile': byId[row['user_id'].toString()]}).toList();
    } catch (error) { _externalOrders = []; _catalogLoadErrors['طلبات الشحن الخارجي'] = error.toString(); }
    try {
      _staffAuditRows = List<Map<String, dynamic>>.from(await client.from('staff_audit_log').select('id,staff_user_id,action,target_type,target_id,reason,metadata,created_at').order('created_at', ascending: false).limit(40));
      final ids = _staffAuditRows.map((row) => row['staff_user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] : List<Map<String, dynamic>>.from(await client.from('profiles').select('id,public_id,display_name').inFilter('id', ids));
      final byId = {for (final p in profiles) p['id'].toString(): p};
      _staffAuditRows = _staffAuditRows.map((row) => {...row, 'profile': byId[row['staff_user_id'].toString()]}).toList();
    } catch (error) { _staffAuditRows = []; _catalogLoadErrors['سجل المشرفين'] = error.toString(); }
    await _loadMomentModeration();
    if (mounted) setState(() {});
  }

  Future<void> _toggleAdminRecord(String table, String id, bool active, {String? itemType, bool hasImage = true}) async {
    if (table == 'shop_items' && !active &&
        ['profile_frame', 'room_background'].contains(itemType) && !hasImage) {
      _showNotice('لا يمكن نشر إطار أو خلفية قبل ربط صورته.');
      return;
    }
    try {
      final payload = <String, dynamic>{'active': !active};
      if (table == 'shop_items') payload['updated_at'] = DateTime.now().toUtc().toIso8601String();
      await HamsatSupabase.client.from(table).update(payload).eq('id', id);
      await _loadAdminCatalog();
      _showNotice('تم تحديث حالة العنصر.');
    } catch (error) { _showNotice('تعذر تحديث العنصر: ' + error.toString()); }
  }

  Future<void> _editAdminGift(Map<String, dynamic> gift) async {
    final name = TextEditingController(text: (gift['name'] ?? '').toString());
    final price = TextEditingController(text: (gift['price'] ?? '').toString());
    final icon = TextEditingController(text: (gift['icon'] ?? '🎁').toString());
    final image = TextEditingController(text: (gift['image_url'] ?? '').toString());
    final animation = TextEditingController(text: (gift['animation_url'] ?? '').toString());
    final description = TextEditingController(text: (gift['description'] ?? '').toString());
    var category = (gift['category'] ?? 'app').toString();
    var active = gift['active'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: Text(gift['id'] == null ? 'إضافة هدية جديدة' : 'تعديل الهدية', style: const TextStyle(color: HamsatColors.gold)),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الهدية')),
            TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر Coins')),
            TextField(controller: icon, decoration: const InputDecoration(labelText: 'الرمز الاحتياطي')),
            DropdownButtonFormField<String>(
              value: category, dropdownColor: HamsatColors.surface,
              decoration: const InputDecoration(labelText: 'الفئة'),
              items: const [
                DropdownMenuItem(value: 'app', child: Text('ثابتة')),
                DropdownMenuItem(value: 'lucky', child: Text('الحظ')),
                DropdownMenuItem(value: 'event', child: Text('مناسبات')),
                DropdownMenuItem(value: 'special', child: Text('فخمة')),
              ],
              onChanged: (value) { if (value != null) setDialogState(() => category = value); },
            ),
            TextField(controller: image, decoration: const InputDecoration(labelText: 'رابط الصورة')),
            TextField(controller: animation, decoration: const InputDecoration(labelText: 'رابط الحركة')),
            TextField(controller: description, maxLines: 2, decoration: const InputDecoration(labelText: 'الوصف')),
            SwitchListTile(value: active, onChanged: (value) => setDialogState(() => active = value), title: const Text('منشورة')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final parsedPrice = int.tryParse(price.text.trim());
      if (name.text.trim().isEmpty || icon.text.trim().isEmpty || parsedPrice == null || parsedPrice <= 0) {
        _showNotice('تحققي من اسم الهدية وسعرها.');
      } else {
        try {
          await HamsatSupabase.client.from('gifts').upsert({
            'id': gift['id'] ?? _giftRequestId(),
            'name': name.text.trim(), 'price': parsedPrice, 'icon': icon.text.trim(), 'category': category,
            'image_url': image.text.trim().isEmpty ? null : image.text.trim(),
            'animation_url': animation.text.trim().isEmpty ? null : animation.text.trim(),
            'description': description.text.trim(), 'active': active,
          }, onConflict: 'id');
          await _loadAdminCatalog();
          _showNotice('تم حفظ تعديلات الهدية.');
        } catch (error) { _showNotice('تعذر حفظ الهدية: ' + error.toString()); }
      }
    }
    name.dispose(); price.dispose(); icon.dispose(); image.dispose(); animation.dispose(); description.dispose();
  }

  Future<void> _saveTopupPackage() async {
    if (_savingTopup) return;
    final id = _topupId.text.trim();
    final name = _topupName.text.trim();
    final coins = int.tryParse(_topupCoins.text.trim());
    final price = int.tryParse(_topupPrice.text.trim());
    final sort = int.tryParse(_topupSort.text.trim()) ?? 0;
    if (id.isEmpty || name.isEmpty || coins == null || coins <= 0 || price == null || price <= 0) {
      _showNotice('أدخلي رمز الباقة واسمها وعدد العملات والسعر بشكل صحيح.');
      return;
    }
    setState(() => _savingTopup = true);
    try {
      await HamsatSupabase.client.from('topup_packages').upsert({
        'id': id, 'name': name, 'coins': coins, 'price_dzd': price,
        'sort_order': sort, 'active': _topupActive,
      }, onConflict: 'id');
      _topupId.clear(); _topupName.clear(); _topupCoins.clear(); _topupPrice.clear(); _topupSort.text = '0';
      await _loadAdminCatalog();
      _showNotice('تم حفظ باقة الشحن.');
    } catch (error) { _showNotice('تعذر حفظ باقة الشحن: ' + error.toString()); }
    finally { if (mounted) setState(() => _savingTopup = false); }
  }

  Future<void> _saveStaffPermissions() async {
    if (_savingStaff) return;
    final publicId = int.tryParse(_staffPublicId.text.trim());
    if (publicId == null || publicId <= 0) { _showNotice('أدخلي المعرّف العام الصحيح للمسؤول.'); return; }
    if (_staffPermissions.isEmpty) { _showNotice('اختاري صلاحية واحدة على الأقل.'); return; }
    if (_staffPermissions.contains('catalog_grant') && _staffAllowedItems.isEmpty) {
      _showNotice('اختاري إطاراً أو دخولية مسموحة لهذه الصلاحية.'); return;
    }
    setState(() => _savingStaff = true);
    try {
      final lookup = await HamsatSupabase.client.functions.invoke(
        'admin-user-directory', body: {'search': publicId.toString(), 'offset': 0, 'limit': 1});
      final directory = Map<String, dynamic>.from(lookup.data as Map);
      if (directory['error'] != null) throw Exception(directory['error']);
      final users = List<Map<String, dynamic>>.from(directory['users'] ?? []);
      final matches = users.where((user) => int.tryParse(user['public_id'].toString()) == publicId);
      if (matches.isEmpty) throw Exception('لم يتم العثور على عضو بهذا المعرّف.');
      final target = matches.first;
      if (target['role'] == 'admin') throw Exception('لا يمكن تعيين صلاحيات مساعدة لحساب المديرة.');
      await HamsatSupabase.client.rpc('assign_staff_permissions_v2', params: {
        'p_user_id': target['id'],
        'p_permissions': _staffPermissions.toList(),
        'p_allowed_catalog_items': _staffPermissions.contains('catalog_grant') ? _staffAllowedItems.toList() : <String>[],
        'p_active': _staffActive,
      });
      _staffPublicId.clear(); _staffPermissions.clear(); _staffAllowedItems.clear();
      await _loadAdminCatalog();
      _showNotice('تم حفظ صلاحيات المسؤول المساعد.');
    } catch (error) { _showNotice('تعذر حفظ الصلاحيات: ' + error.toString()); }
    finally { if (mounted) setState(() => _savingStaff = false); }
  }

  Future<void> _toggleStaff(Map<String, dynamic> row, {required bool revoke}) async {
    try {
      await HamsatSupabase.client.rpc('assign_staff_permissions', params: {
        'p_user_id': row['user_id'].toString(),
        'p_permissions': revoke ? <String>[] : List<String>.from(row['permissions'] ?? []),
        'p_active': revoke ? false : !(row['active'] == true),
      });
      await _loadAdminCatalog();
      _showNotice(revoke ? 'تم سحب جميع صلاحيات المسؤول.' : 'تم تحديث حالة المسؤول.');
    } catch (error) { _showNotice('تعذر تحديث صلاحيات المسؤول: ' + error.toString()); }
  }

  Widget _adminSectionCard({required String title, required Widget icon, required Widget child}) => Container(
    margin: const EdgeInsets.only(bottom: 2), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: HamsatColors.surface, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .2))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [icon, const SizedBox(width: 8),
        Expanded(child: Text(title, textDirection: TextDirection.rtl,
          style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 15)))]),
      const SizedBox(height: 10), child,
    ]),
  );

  Widget _adminCatalogManager() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Align(
      alignment: AlignmentDirectional.centerEnd,
      child: FilledButton.icon(
        onPressed: () => _editAdminGift({}),
        icon: const Icon(Icons.add_rounded),
        label: const Text('إضافة هدية جديدة'),
        style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
      ),
    ),
    const SizedBox(height: 8),
    _adminSectionCard(title: 'كتالوج الهدايا', icon: const HamsatSvgIcon(name: 'gift', size: 22),
      child: _adminGifts.isEmpty
        ? const Text('لا توجد هدايا مسجلة حالياً.', style: TextStyle(color: Colors.white54))
        : Column(children: _adminGifts.map((gift) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: gift['image_url'] != null
              ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(gift['image_url'].toString(), width: 44, height: 44, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, color: HamsatColors.gold)))
              : const Icon(Icons.card_giftcard, color: HamsatColors.gold),
            title: Text((gift['name'] ?? 'هدية').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
            subtitle: Text(gift['price'].toString() + ' Coins · ' + gift['category'].toString() + ' · ' + (gift['active'] == true ? 'منشورة' : 'مخفية'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: Wrap(children: [
              IconButton(onPressed: () => _editAdminGift(gift), icon: const Icon(Icons.edit_outlined, color: HamsatColors.gold)),
              IconButton(onPressed: () => _toggleAdminRecord('gifts', gift['id'].toString(), gift['active'] == true),
                icon: Icon(gift['active'] == true ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: HamsatColors.gold)),
            ]),
          )).toList())),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'المتجر والإطارات والدخوليات', icon: const HamsatSvgIcon(name: 'shop', size: 22),
      child: _adminShopItems.isEmpty
        ? const Text('لا توجد عناصر متجر مسجلة حالياً.', style: TextStyle(color: Colors.white54))
        : Column(children: _adminShopItems.map((item) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: item['image_url'] != null
              ? ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(item['image_url'].toString(), width: 44, height: 44, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined, color: HamsatColors.gold)))
              : const Icon(Icons.inventory_2_outlined, color: HamsatColors.gold),
            title: Text((item['name'] ?? 'عنصر').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
            subtitle: Text(item['item_type'].toString() + ' · ' + item['price'].toString() + ' Coins · ' + (item['active'] == true ? 'منشور' : 'مخفي'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: IconButton(onPressed: () => _toggleAdminRecord('shop_items', item['id'].toString(), item['active'] == true,
              itemType: item['item_type']?.toString(), hasImage: (item['image_url'] ?? '').toString().isNotEmpty),
              icon: Icon(item['active'] == true ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: HamsatColors.gold)),
          )).toList())),
  ]);

  Widget _adminTopupManager() => _adminSectionCard(title: 'باقات الشحن', icon: const HamsatSvgIcon(name: 'coins', size: 22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_topupLoadError != null) Text('جدول الباقات غير متاح: ' + _topupLoadError!,
        style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)),
      if (_topupLoadError == null && _topupPackages.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('لا توجد باقات شحن مسجلة حالياً.',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white54, fontSize: 12)),
        ),
      ..._topupPackages.map((pack) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text((pack['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
        subtitle: Text(pack['coins'].toString() + ' Coins · ' + pack['price_dzd'].toString() + ' دج · ' + (pack['active'] == true ? 'نشطة' : 'متوقفة'),
          style: const TextStyle(color: Colors.white54, fontSize: 11)),
        trailing: IconButton(onPressed: () => _toggleAdminRecord('topup_packages', pack['id'].toString(), pack['active'] == true),
          icon: Icon(pack['active'] == true ? Icons.pause_circle_outline : Icons.play_circle_outline, color: HamsatColors.gold)),
      )),
      const Divider(color: Color(0x336E5630)),
      const Text('إضافة أو تحديث باقة', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
      TextField(controller: _topupId, decoration: const InputDecoration(labelText: 'رمز الباقة')),
      TextField(controller: _topupName, decoration: const InputDecoration(labelText: 'اسم الباقة')),
      TextField(controller: _topupCoins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد Coins')),
      TextField(controller: _topupPrice, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر بالدينار الجزائري')),
      TextField(controller: _topupSort, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ترتيب العرض')),
      SwitchListTile(value: _topupActive, onChanged: (v) => setState(() => _topupActive = v), title: const Text('تفعيل الباقة')),
      FilledButton(onPressed: _savingTopup ? null : _saveTopupPackage,
        style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
        child: Text(_savingTopup ? 'جارٍ الحفظ...' : 'حفظ الباقة')),
    ]));

  Widget _adminStaffManager() => _adminSectionCard(title: 'المسؤولون المساعدون والصلاحيات', icon: const HamsatSvgIcon(name: 'castle', size: 22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_staffLoadError != null) Text('تعذر تحميل المسؤولين: ' + _staffLoadError!,
        style: const TextStyle(color: Colors.orangeAccent, fontSize: 11)),
      if (_staffLoadError == null && _staffRoles.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text('لا يوجد مسؤولون مساعدون مسجلون حالياً.',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white54, fontSize: 12)),
        ),
      ..._staffRoles.map((row) {
        final profile = row['profile'] as Map<String, dynamic>?;
        final name = (profile?['display_name'] ?? profile?['handle'] ?? 'عضو فريق').toString();
        final permissions = List<String>.from(row['permissions'] ?? []);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(name, style: const TextStyle(color: Color(0xFFF4E7CC))),
          subtitle: Text('ID ' + (profile?['public_id'] ?? '—').toString() + ' · ' + permissions.join('، ') + ' · ' + (row['active'] == true ? 'نشط' : 'متوقف'),
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
          trailing: PopupMenuButton<String>(color: HamsatColors.surface,
            onSelected: (value) => _toggleStaff(row, revoke: value == 'revoke'),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'toggle', child: Text('تفعيل / إيقاف')),
              PopupMenuItem(value: 'revoke', child: Text('سحب الصلاحيات')),
            ]),
        );
      }),
      const Divider(color: Color(0x336E5630)),
      const Text('تعيين مسؤول مساعد بالـ ID', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
      TextField(controller: _staffPublicId, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المعرّف العام للعضو')),
      ...const [
        ('room_moderation', 'إدارة الغرف'),
        ('report_review', 'مراجعة البلاغات'),
        ('catalog_grant', 'إهداء عناصر محددة من الكتالوج'),
        ('user_ban', 'حظر المستخدمين'),
        ('moment_moderation', 'إدارة اللحظات والتعليقات'),
      ].map((entry) => CheckboxListTile(
        dense: true, contentPadding: EdgeInsets.zero,
        value: _staffPermissions.contains(entry.$1),
        onChanged: (value) => setState(() {
          if (value == true) { _staffPermissions.add(entry.$1); } else { _staffPermissions.remove(entry.$1); }
        }),
        title: Text(entry.$2, style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 12)),
      )),
      if (_staffPermissions.contains('catalog_grant')) ...[
        const Text('العناصر المسموح بإهدائها', style: TextStyle(color: Colors.white70, fontSize: 12)),
        if (_staffCatalog.isEmpty)
          const Text('لا توجد عناصر نشطة متاحة للتحديد من الكتالوج.',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white54, fontSize: 11)),
        ..._staffCatalog.map((item) => CheckboxListTile(
          dense: true, contentPadding: EdgeInsets.zero,
          value: _staffAllowedItems.contains(item['id'].toString()),
          onChanged: (value) => setState(() {
            if (value == true) { _staffAllowedItems.add(item['id'].toString()); } else { _staffAllowedItems.remove(item['id'].toString()); }
          }),
          title: Text((item['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 12)),
        )),
      ],
      SwitchListTile(value: _staffActive, onChanged: (v) => setState(() => _staffActive = v), title: const Text('تفعيل المسؤول بعد الحفظ')),
      FilledButton(onPressed: _savingStaff ? null : _saveStaffPermissions,
        style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
        child: Text(_savingStaff ? 'جارٍ الحفظ...' : 'حفظ الصلاحيات')),
    ]));


  Future<void> _loadMomentModeration() async {
    final client = HamsatSupabase.client;
    try {
      final reports = List<Map<String, dynamic>>.from(await client.from('moment_reports')
        .select('id,moment_id,reporter_id,reported_user_id,reason,details,status,created_at').order('created_at', ascending: false).limit(100));
      final commentReports = List<Map<String, dynamic>>.from(await client.from('moment_comment_reports')
        .select('id,comment_id,reporter_id,reported_user_id,reason,details,status,created_at').order('created_at', ascending: false).limit(100));
      final settings = await client.from('moment_moderation_settings')
        .select('auto_hide_enabled,auto_hide_threshold').eq('id', true).maybeSingle();
      if (settings != null) {
        _momentAutoHideEnabled = settings['auto_hide_enabled'] == true;
        _momentAutoHideThreshold = ((settings['auto_hide_threshold'] as num?)?.toDouble() ?? 5).clamp(2, 100).toDouble();
      }
      final profileIds = <String>{
        ...reports.expand((r) => [r['reporter_id'].toString(), r['reported_user_id'].toString()]),
        ...commentReports.expand((r) => [r['reporter_id'].toString(), r['reported_user_id'].toString()]),
      }.toList();
      final profiles = profileIds.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await client.from('profiles')
          .select('id,public_id,display_name,handle').inFilter('id', profileIds));
      final byId = {for (final p in profiles) p['id'].toString(): p};
      final momentIds = reports.map((r) => r['moment_id'].toString()).toSet().toList();
      final moments = momentIds.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await client.from('moments').select('id,is_hidden').inFilter('id', momentIds));
      final byMoment = {for (final m in moments) m['id'].toString(): m};
      final commentIds = commentReports.map((r) => r['comment_id']).toSet().toList();
      final comments = commentIds.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await client.from('moment_comments')
          .select('id,moment_id,body,user_id').inFilter('id', commentIds));
      final byComment = {for (final c in comments) c['id'].toString(): c};
      _momentReports = reports.map((r) => {
        ...r,
        'reporter': byId[r['reporter_id'].toString()],
        'reported': byId[r['reported_user_id'].toString()],
        'moment': byMoment[r['moment_id'].toString()],
      }).toList();
      _momentCommentReports = commentReports.map((r) => {
        ...r,
        'reporter': byId[r['reporter_id'].toString()],
        'reported': byId[r['reported_user_id'].toString()],
        'comment': byComment[r['comment_id'].toString()],
      }).toList();
    } catch (error) {
      _showNotice('تعذر تحميل بلاغات اللحظات: ' + error.toString());
    }
  }




  Future<void> _updateFeedback(Map<String, dynamic> row, String status) async {
    try {
      await HamsatSupabase.client.rpc('admin_update_user_feedback', params: {
        'p_feedback_id': row['id'], 'p_status': status,
      });
      await _loadAdminCatalog();
      _showNotice('تم تحديث حالة الملاحظة.');
    } catch (error) { _showNotice('تعذر تحديث الملاحظة: ' + error.toString()); }
  }

  Widget _adminOperationsHistory() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _adminSectionCard(title: 'ملاحظات الأعضاء', icon: const HamsatSvgIcon(name: 'tasks', size: 22),
      child: _feedbackRows.isEmpty
        ? const Text('لا توجد ملاحظات واردة.', style: TextStyle(color: Colors.white54))
        : Column(children: _feedbackRows.map((row) {
            final profile = row['profile'] as Map<String, dynamic>?;
            return Container(
              margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(row['feedback_type'].toString() + ' · ' + row['status'].toString(),
                  style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
                Text('العضو ID ' + (profile?['public_id'] ?? '—').toString() + ' · ' + (profile?['display_name'] ?? 'عضو').toString(),
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
                Text((row['body'] ?? '').toString(), style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 12)),
                Wrap(spacing: 5, children: [
                  TextButton(onPressed: () => _updateFeedback(row, 'reviewing'), child: const Text('مراجعة')),
                  TextButton(onPressed: () => _updateFeedback(row, 'resolved'), child: const Text('تم الحل')),
                  TextButton(onPressed: () => _updateFeedback(row, 'dismissed'), child: const Text('إغلاق')),
                ]),
              ]),
            );
          }).toList())),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'طلبات الشحن الخارجية · عرض فقط', icon: const HamsatSvgIcon(name: 'coins', size: 22),
      child: _externalOrders.isEmpty
        ? const Text('لا توجد طلبات شحن خارجية حالياً.', style: TextStyle(color: Colors.white54))
        : Column(children: _externalOrders.map((row) {
            final profile = row['profile'] as Map<String, dynamic>?;
            final status = (row['status'] ?? '').toString();
            final statusLabel = {'pending':'بانتظار التحقق','paid':'مدفوع','failed':'فشل الدفع','cancelled':'ملغى'}[status] ?? status;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('طلب ' + row['id'].toString().substring(0, 8), style: const TextStyle(color: Color(0xFFF4E7CC))),
              subtitle: Text(
                'ID ' + (profile?['public_id'] ?? '—').toString() +
                ' · ' + row['coins'].toString() + ' Coins · ' +
                row['price_dzd'].toString() + ' دج · ' +
                row['payment_provider'].toString() + ' · ' + statusLabel +
                '\\nمرجع الدفع: ' + (row['provider_reference'] ?? 'غير متوفر').toString() +
                ' · ' + (DateTime.tryParse((row['created_at'] ?? '').toString())?.toLocal().toString() ?? ''),
                style: const TextStyle(color: Colors.white54, fontSize: 10)),
            );
          }).toList()),
    ),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'سجل إجراءات المسؤولين', icon: const HamsatSvgIcon(name: 'medal', size: 22),
      child: _staffAuditRows.isEmpty
        ? const Text('لا توجد إجراءات مسجلة بعد.', style: TextStyle(color: Colors.white54))
        : Column(children: _staffAuditRows.map((row) {
            final profile = row['profile'] as Map<String, dynamic>?;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text((row['action'] ?? '').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
              subtitle: Text((profile?['display_name'] ?? 'مسؤول').toString() + ' · ID ' + (profile?['public_id'] ?? '—').toString() + ' · ' + (row['target_type'] ?? '').toString() + ' ' + (row['target_id'] ?? '').toString(),
                style: const TextStyle(color: Colors.white54, fontSize: 10)),
            );
          }).toList()),
    ),
  ]);


  Future<void> _toggleAdminAgency(Map<String, dynamic> agency) async {
    final active = agency['status'] == 'active';
    try {
      await HamsatSupabase.client.rpc('admin_update_agency', params: {
        'p_agency_id': agency['id'].toString(),
        'p_status': active ? 'suspended' : 'active',
        'p_commission_percent': (agency['commission_percent'] as num?)?.toDouble() ?? 0,
        'p_agent_commission_percent': (agency['agent_commission_percent'] as num?)?.toDouble() ?? 0,
      });
      await _loadAdminCatalog();
      _showNotice(active ? 'تم إيقاف الوكالة.' : 'تم تفعيل الوكالة.');
    } catch (error) { _showNotice('تعذر تحديث الوكالة: ' + error.toString()); }
  }

  Future<void> _createAdminAgency() async {
    if (_savingAgency) return;
    final name = _agencyName.text.trim();
    final ownerId = int.tryParse(_agencyOwnerPublicId.text.trim());
    final commission = double.tryParse(_agencyCommission.text.trim());
    final agentCommission = double.tryParse(_agencyAgentCommission.text.trim());
    if (name.length < 2 || ownerId == null || ownerId <= 0 ||
        commission == null || commission < 0 || commission > 100 ||
        agentCommission == null || agentCommission < 0 || agentCommission > 100) {
      _showNotice('تحققي من اسم الوكالة ومعرّف المالك ونسب العمولات (0–100).');
      return;
    }
    setState(() => _savingAgency = true);
    try {
      final result = await HamsatSupabase.client.rpc('admin_create_agency', params: {
        'p_name': name,
        'p_type': _agencyType,
        'p_owner_public_id': ownerId,
        'p_commission_percent': commission,
        'p_agent_commission_percent': agentCommission,
      });
      _agencyName.clear();
      _agencyOwnerPublicId.clear();
      _agencyCommission.text = '0';
      _agencyAgentCommission.text = '0';
      await _loadAdminCatalog();
      _showNotice('تم إنشاء الوكالة: $result');
    } catch (error) {
      _showNotice('تعذر إنشاء الوكالة: $error');
    } finally {
      if (mounted) setState(() => _savingAgency = false);
    }
  }

  Future<void> _addAdminAgencyMember() async {
    if (_savingAgencyMember) return;
    final publicId = int.tryParse(_agencyMemberPublicId.text.trim());
    final agencyId = _selectedAgencyId;
    if (agencyId == null || publicId == null || publicId <= 0) {
      _showNotice('اختاري وكالة وأدخلي المعرّف العام الصحيح للعضو.');
      return;
    }
    setState(() => _savingAgencyMember = true);
    try {
      await HamsatSupabase.client.rpc('agency_add_member', params: {
        'p_agency_id': agencyId,
        'p_member_public_id': publicId,
        'p_role': _agencyMemberRole,
      });
      _agencyMemberPublicId.clear();
      await _loadAdminCatalog();
      _showNotice('تمت إضافة العضو إلى الوكالة.');
    } catch (error) {
      _showNotice('تعذرت إضافة العضو: $error');
    } finally {
      if (mounted) setState(() => _savingAgencyMember = false);
    }
  }

  Widget _adminAgencyManager() => _adminSectionCard(
    title: 'إدارة الوكالات',
    icon: const HamsatSvgIcon(name: 'agency', size: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('إنشاء وكالة جديدة', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
        TextField(controller: _agencyName, decoration: const InputDecoration(labelText: 'اسم الوكالة')),
        DropdownButtonFormField<String>(
          value: _agencyType,
          decoration: const InputDecoration(labelText: 'نوع الوكالة'),
          items: const [
            DropdownMenuItem(value: 'recharge', child: Text('شحن')),
            DropdownMenuItem(value: 'hosts', child: Text('مضيفون')),
            DropdownMenuItem(value: 'both', child: Text('شحن ومضيفون')),
          ],
          onChanged: (value) { if (value != null) setState(() => _agencyType = value); },
        ),
        TextField(controller: _agencyOwnerPublicId, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المعرّف العام لمالك الوكالة')),
        TextField(controller: _agencyCommission, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'عمولة الوكالة % (0–100)')),
        TextField(controller: _agencyAgentCommission, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'حصة الوكيل من العمولة % (0–100)')),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _savingAgency ? null : _createAdminAgency,
          style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
          child: Text(_savingAgency ? 'جارٍ إنشاء الوكالة...' : 'إنشاء الوكالة'),
        ),
        const Divider(color: Color(0x336E5630), height: 28),
        const Text('الوكالات الحالية', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
        if (_adminAgencies.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('لا توجد وكالات مسجلة حالياً.', style: TextStyle(color: Colors.white54)),
          )
        else
          ..._adminAgencies.map((agency) {
            final owner = agency['owner'] as Map<String, dynamic>?;
            final active = agency['status'] == 'active';
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text((agency['name'] ?? 'وكالة').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
              subtitle: Text(
                (agency['agency_type'] ?? '').toString() + ' · المالك ID ' + (owner?['public_id'] ?? '—').toString() +
                ' · عمولة الوكالة ' + (agency['commission_percent'] ?? 0).toString() + '% · ' + (active ? 'نشطة' : 'متوقفة'),
                style: const TextStyle(color: Colors.white54, fontSize: 10),
              ),
              trailing: TextButton(
                onPressed: () => _toggleAdminAgency(agency),
                child: Text(active ? 'إيقاف' : 'تفعيل'),
              ),
            );
          }),
        const Divider(color: Color(0x336E5630), height: 28),
        const Text('إضافة عضو إلى وكالة', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
        if (_adminAgencies.isEmpty)
          const Text('أنشئي وكالة أولاً لتتمكني من إضافة الأعضاء.', style: TextStyle(color: Colors.white54, fontSize: 12))
        else ...[
          DropdownButtonFormField<String>(
            value: _selectedAgencyId,
            decoration: const InputDecoration(labelText: 'الوكالة'),
            items: _adminAgencies.map((agency) => DropdownMenuItem<String>(
              value: agency['id'].toString(),
              child: Text((agency['name'] ?? 'وكالة').toString()),
            )).toList(),
            onChanged: (value) => setState(() => _selectedAgencyId = value),
          ),
          TextField(controller: _agencyMemberPublicId, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'المعرّف العام للعضو')),
          DropdownButtonFormField<String>(
            value: _agencyMemberRole,
            decoration: const InputDecoration(labelText: 'صلاحية العضو'),
            items: const [
              DropdownMenuItem(value: 'manager', child: Text('مدير')),
              DropdownMenuItem(value: 'agent', child: Text('وكيل شحن')),
              DropdownMenuItem(value: 'host', child: Text('مضيف')),
              DropdownMenuItem(value: 'support', child: Text('دعم')),
            ],
            onChanged: (value) { if (value != null) setState(() => _agencyMemberRole = value); },
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _savingAgencyMember ? null : _addAdminAgencyMember,
            child: Text(_savingAgencyMember ? 'جارٍ إضافة العضو...' : 'إضافة العضو'),
          ),
        ],
      ],
    ),
  );

  Future<void> _editBombLevel(Map<String, dynamic> level) async {
    final threshold = TextEditingController(text: level['threshold'].toString());
    final minimum = TextEditingController(text: level['reward_min'].toString());
    final maximum = TextEditingController(text: level['reward_max'].toString());
    var active = level['active'] == true;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: Text('إعداد LV.' + level['level'].toString(), style: const TextStyle(color: HamsatColors.gold)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: threshold, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'نقاط الوصول')),
            TextField(controller: minimum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'أقل مكافأة')),
            TextField(controller: maximum, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'أعلى مكافأة')),
            SwitchListTile(value: active, onChanged: (v) => setDialogState(() => active = v), title: const Text('تفعيل المستوى')),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (saved == true) {
      final t = int.tryParse(threshold.text.trim());
      final min = int.tryParse(minimum.text.trim());
      final max = int.tryParse(maximum.text.trim());
      if (t == null || t <= 0 || min == null || min < 0 || max == null || max < min) {
        _showNotice('تحققي من نقاط الوصول وقيم المكافأة.');
      } else {
        try {
          await HamsatSupabase.client.from('room_bomb_levels').upsert({
            'level': level['level'], 'threshold': t, 'reward_min': min,
            'reward_max': max, 'active': active,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'level');
          await _loadAdminCatalog();
          _showNotice('تم حفظ إعدادات القنبلة.');
        } catch (error) { _showNotice('تعذر حفظ المستوى: ' + error.toString()); }
      }
    }
    threshold.dispose(); minimum.dispose(); maximum.dispose();
  }

  Future<void> _toggleAdminGame(Map<String, dynamic> game) async {
    try {
      await HamsatSupabase.client.from('games').update({
        'active': !(game['active'] == true),
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', game['id'].toString());
      await _loadAdminCatalog();
      _showNotice('تم تحديث حالة اللعبة.');
    } catch (error) { _showNotice('تعذر تحديث اللعبة: ' + error.toString()); }
  }

  Widget _adminRoomSystems() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _adminSectionCard(title: 'مستويات قنبلة الغرفة', icon: const HamsatSvgIcon(name: 'trophy', size: 22),
      child: _bombLevels.isEmpty
        ? const Text('لا توجد مستويات قنبلة مسجلة.', style: TextStyle(color: Colors.white54))
        : Column(children: _bombLevels.map((level) => ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('LV.' + level['level'].toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
            subtitle: Text(level['threshold'].toString() + ' نقطة · مكافأة ' + level['reward_min'].toString() + '–' + level['reward_max'].toString() + ' · ' + (level['active'] == true ? 'مفعّل' : 'متوقف'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: IconButton(onPressed: () => _editBombLevel(level),
              icon: const Icon(Icons.edit_outlined, color: HamsatColors.gold)),
          )).toList())),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'الألعاب داخل الغرف', icon: const HamsatSvgIcon(name: 'trophy', size: 22),
      child: _adminGames.isEmpty
        ? const Text('لا توجد ألعاب مسجلة.', style: TextStyle(color: Colors.white54))
        : Column(children: _adminGames.map((game) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Text((game['icon'] ?? '🎮').toString(), style: const TextStyle(fontSize: 22)),
            title: Text((game['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFFF4E7CC))),
            subtitle: Text(game['game_type'].toString() + ' · ' + (game['active'] == true ? 'نشطة' : 'متوقفة'),
              style: const TextStyle(color: Colors.white54, fontSize: 11)),
            trailing: IconButton(onPressed: () => _toggleAdminGame(game),
              icon: Icon(game['active'] == true ? Icons.pause_circle_outline : Icons.play_circle_outline, color: HamsatColors.gold)),
          )).toList())),
  ]);


  Future<void> _setMomentReportStatus(Map<String, dynamic> report, String status) async {
    try {
      await HamsatSupabase.client.rpc('staff_update_moment_report', params: {
        'p_report_id': report['id'], 'p_status': status,
      });
      await _loadMomentModeration();
      if (mounted) setState(() {});
    } catch (error) { _showNotice('تعذر تحديث بلاغ اللحظة: ' + error.toString()); }
  }

  Future<void> _setMomentVisibility(Map<String, dynamic> report, bool hidden) async {
    try {
      await HamsatSupabase.client.rpc('staff_set_moment_visibility', params: {
        'p_moment_id': report['moment_id'].toString(), 'p_hidden': hidden,
      });
      await _loadMomentModeration();
      if (mounted) setState(() {});
      _showNotice(hidden ? 'تم إخفاء اللحظة.' : 'تم إظهار اللحظة.');
    } catch (error) { _showNotice('تعذر تحديث ظهور اللحظة: ' + error.toString()); }
  }

  Future<void> _setMomentCommentStatus(Map<String, dynamic> report, String status) async {
    try {
      await HamsatSupabase.client.rpc('staff_update_moment_comment_report', params: {
        'p_report_id': report['id'], 'p_status': status,
      });
      await _loadMomentModeration();
      if (mounted) setState(() {});
    } catch (error) { _showNotice('تعذر تحديث بلاغ التعليق: ' + error.toString()); }
  }

  Future<void> _deleteMomentComment(Map<String, dynamic> report) async {
    final comment = report['comment'] as Map<String, dynamic>?;
    if (comment == null) { _showNotice('التعليق غير موجود أو حُذف مسبقاً.'); return; }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('حذف التعليق المخالف', style: TextStyle(color: HamsatColors.gold)),
        content: const Text('سيتم حذف التعليق وتسجيل الإجراء الإداري.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await HamsatSupabase.client.rpc('staff_delete_moment_comment', params: {
        'p_comment_id': comment['id'],
      });
      await _loadMomentModeration();
      if (mounted) setState(() {});
      _showNotice('تم حذف التعليق وتسجيل الإجراء.');
    } catch (error) { _showNotice('تعذر حذف التعليق: ' + error.toString()); }
  }

  Future<void> _saveMomentModerationSettings() async {
    if (_savingMomentSettings) return;
    final user = HamsatSupabase.client.auth.currentUser;
    if (user == null) { _showNotice('يرجى تسجيل الدخول أولاً.'); return; }
    setState(() => _savingMomentSettings = true);
    try {
      await HamsatSupabase.client.from('moment_moderation_settings').upsert({
        'id': true,
        'auto_hide_enabled': _momentAutoHideEnabled,
        'auto_hide_threshold': _momentAutoHideThreshold.round(),
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'id');
      _showNotice('تم حفظ إعدادات الإخفاء التلقائي للّحظات.');
    } catch (error) {
      _showNotice('تعذر حفظ إعدادات الإشراف: $error');
    } finally {
      if (mounted) setState(() => _savingMomentSettings = false);
    }
  }

  Widget _momentModerationSettingsCard() => _adminSectionCard(
    title: 'إعدادات الإخفاء التلقائي',
    icon: const Icon(Icons.shield_outlined, color: HamsatColors.gold, size: 22),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: _momentAutoHideEnabled,
        onChanged: (value) => setState(() => _momentAutoHideEnabled = value),
        title: const Text('إخفاء اللحظة تلقائياً عند تكرار البلاغات',
          style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 13)),
      ),
      Text('عدد البلاغات المطلوبة: ${_momentAutoHideThreshold.round()}',
        textDirection: TextDirection.rtl,
        style: const TextStyle(color: Colors.white70, fontSize: 12)),
      Slider(
        min: 2, max: 100, divisions: 98,
        value: _momentAutoHideThreshold,
        onChanged: _momentAutoHideEnabled
          ? (value) => setState(() => _momentAutoHideThreshold = value)
          : null,
        activeColor: HamsatColors.gold,
      ),
      Align(alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: _savingMomentSettings ? null : _saveMomentModerationSettings,
          style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold,
            foregroundColor: const Color(0xFF171109)),
          child: Text(_savingMomentSettings ? 'جارٍ الحفظ...' : 'حفظ إعدادات الإشراف'),
        ),
      ),
    ]),
  );

  Widget _adminMomentModeration() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    _momentModerationSettingsCard(),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'بلاغات اللحظات', icon: const HamsatSvgIcon(name: 'calendar', size: 22),
      child: _momentReports.isEmpty
        ? const Text('لا توجد بلاغات لحظات حالياً.', style: TextStyle(color: Colors.white54))
        : Column(children: _momentReports.map((report) {
            final reporter = report['reporter'] as Map<String, dynamic>?;
            final reported = report['reported'] as Map<String, dynamic>?;
            final moment = report['moment'] as Map<String, dynamic>?;
            final hidden = moment?['is_hidden'] == true;
            return Container(
              margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('بلاغ #' + report['id'].toString() + ' · ' + report['status'].toString(),
                  style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
                Text('صاحب اللحظة: ' + (reported?['display_name'] ?? 'عضو').toString() +
                  ' · المبلّغ ID: ' + (reporter?['public_id'] ?? '—').toString(),
                  style: const TextStyle(color: Colors.white60, fontSize: 11)),
                Text(report['reason'].toString() + ' · ' + (report['details'] ?? 'لا توجد تفاصيل').toString(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Wrap(spacing: 5, children: [
                  TextButton(onPressed: () => _setMomentReportStatus(report, 'reviewing'), child: const Text('مراجعة')),
                  TextButton(onPressed: () => _setMomentReportStatus(report, 'resolved'), child: const Text('حل')),
                  TextButton(onPressed: () => _setMomentReportStatus(report, 'dismissed'), child: const Text('إغلاق')),
                  TextButton(onPressed: () => _setMomentVisibility(report, !hidden), child: Text(hidden ? 'إظهار اللحظة' : 'إخفاء اللحظة')),
                ]),
              ]),
            );
          }).toList())),
    const SizedBox(height: 12),
    _adminSectionCard(title: 'بلاغات تعليقات اللحظات', icon: const HamsatSvgIcon(name: 'tasks', size: 22),
      child: _momentCommentReports.isEmpty
        ? const Text('لا توجد بلاغات تعليقات حالياً.', style: TextStyle(color: Colors.white54))
        : Column(children: _momentCommentReports.map((report) {
            final reporter = report['reporter'] as Map<String, dynamic>?;
            final reported = report['reported'] as Map<String, dynamic>?;
            final comment = report['comment'] as Map<String, dynamic>?;
            return Container(
              margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(12)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('بلاغ تعليق #' + report['id'].toString() + ' · ' + report['status'].toString(),
                  style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
                Text('صاحب التعليق: ' + (reported?['display_name'] ?? 'عضو').toString() +
                  ' · المبلّغ ID: ' + (reporter?['public_id'] ?? '—').toString(),
                  style: const TextStyle(color: Colors.white60, fontSize: 11)),
                Text('التعليق: ' + (comment?['body'] ?? 'تم حذف التعليق').toString(),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
                Text(report['reason'].toString() + ' · ' + (report['details'] ?? '').toString(),
                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
                Wrap(spacing: 5, children: [
                  TextButton(onPressed: () => _setMomentCommentStatus(report, 'reviewing'), child: const Text('مراجعة')),
                  TextButton(onPressed: () => _setMomentCommentStatus(report, 'resolved'), child: const Text('حل')),
                  TextButton(onPressed: () => _setMomentCommentStatus(report, 'dismissed'), child: const Text('إغلاق')),
                  if (comment != null) TextButton(onPressed: () => _deleteMomentComment(report), child: const Text('حذف التعليق')),
                ]),
              ]),
            );
          }).toList())),
  ]);


  String _giftRequestId() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _grantShopItem() async {
    if (_grantingGift) return;
    final raw = _giftPublicId.text.trim().toUpperCase();
    final digits = raw.replaceFirst(RegExp(r'^HAMSAT-'), '');
    final publicId = int.tryParse(digits);
    if (publicId == null || publicId <= 0) {
      _showNotice('أدخلي معرّفاً صحيحاً مثل HAMSAT-000007.');
      return;
    }
    final itemId = _selectedGiftItemId;
    final matchingItems = _giftItems.where((entry) => entry['id'].toString() == itemId);
    final item = matchingItems.isEmpty ? null : matchingItems.first;
    if (item == null) {
      _showNotice('اختاري عنصراً متاحاً من الكتالوج.');
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('تأكيد الإهداء الإداري', style: TextStyle(color: HamsatColors.gold)),
        content: Text(
          'إرسال «${item['name']}» إلى HAMSAT-${digits.padLeft(6, '0')}؟ سيضاف إلى حقيبة العضو دون خصم Coins.',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFF4E7CC)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
            child: const Text('إرسال الهدية'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _grantingGift = true);
    try {
      final result = await HamsatSupabase.client.rpc('admin_grant_shop_item', params: {
        'p_public_id': publicId,
        'p_item_id': itemId,
        'p_request_id': _giftRequestId(),
        'p_reason': _giftReason.text.trim().isEmpty ? null : _giftReason.text.trim(),
      });
      final payload = Map<String, dynamic>.from(result as Map);
      if (payload['success'] != true) {
        throw Exception('لم يؤكد الخادم إتمام الإهداء.');
      }
      _giftPublicId.clear();
      _giftReason.clear();
      _showNotice('تم إرسال «${payload['item_name'] ?? item['name']}» إلى HAMSAT-${digits.padLeft(6, '0')} دون خصم Coins.');
    } catch (error) {
      _showNotice('تعذّر إرسال الهدية: $error');
    } finally {
      if (mounted) setState(() => _grantingGift = false);
    }
  }

  Widget _adminItemGiftGrant() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .22)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(children: [
          const HamsatSvgIcon(name: 'gift', size: 23),
          SizedBox(width: 8),
          Text('إهداء العناصر والدخوليات بالـ ID',
            style: TextStyle(color: HamsatColors.gold, fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        const Text('يصل العنصر إلى حقيبة العضو دون خصم Coins من رصيده.',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 12),
        TextField(
          controller: _giftPublicId,
          textDirection: TextDirection.ltr,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'معرّف العضو (HAMSAT-000007)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: _selectedGiftItemId,
          isExpanded: true,
          dropdownColor: HamsatColors.surface,
          decoration: const InputDecoration(labelText: 'العنصر من الكتالوج', border: OutlineInputBorder()),
          items: _giftItems.map((item) => DropdownMenuItem<String>(
            value: item['id'].toString(),
            child: Text('${item['name']} · ${item['item_type']}',
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFF4E7CC))),
          )).toList(),
          onChanged: _loadingGiftItems ? null : (value) => setState(() => _selectedGiftItemId = value),
        ),
        if (_giftItems.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('لا توجد عناصر نشطة أو دخوليات فيديو متاحة للإهداء حالياً.',
              textDirection: TextDirection.rtl,
              style: TextStyle(color: Colors.orangeAccent, fontSize: 11)),
          ),
        const SizedBox(height: 10),
        TextField(
          controller: _giftReason,
          maxLength: 300,
          maxLines: 2,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(labelText: 'سبب الإهداء (اختياري)', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _grantingGift || _loadingGiftItems || _giftItems.isEmpty ? null : _grantShopItem,
          icon: _grantingGift
            ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.send_rounded),
          label: Text(_grantingGift ? 'جارٍ الإرسال...' : 'إرسال الهدية'),
          style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold, foregroundColor: const Color(0xFF171109)),
        ),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _loadingGiftItems ? null : _loadGiftItems,
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('تحديث الكتالوج'),
          ),
        ),
      ],
    ),
  );

  Future<void> _searchUsers() async {
    if (_loadingUsers) return;
    setState(() => _loadingUsers = true);
    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-user-directory',
        body: {
          'search': _userSearch.text.trim(),
          'offset': 0,
          'limit': 50,
        },
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final rows = List<Map<String, dynamic>>.from(payload['users'] as List? ?? const []);
      if (mounted) setState(() => _users = rows);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر البحث في دليل الأعضاء: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingUsers = false);
    }
  }

  Future<void> _moderateUser(
    Map<String, dynamic> user, {
    required String action,
    bool? banned,
  }) async {
    final reasonController = TextEditingController();
    final label = action == 'kick'
        ? 'إنهاء جلسة العضو'
        : (banned == true ? 'حظر العضو' : 'رفع الحظر عن العضو');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(label, style: const TextStyle(color: HamsatColors.gold)),
        content: TextField(
          controller: reasonController,
          maxLength: 300,
          maxLines: 3,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'السبب (اختياري)',
            hintText: 'اكتبي سبب الإجراء',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;

    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-user-moderate',
        body: {
          'user_id': user['id'].toString(),
          'action': action,
          'banned': banned ?? false,
          'reason': reason,
        },
      );
      final payload = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      await _searchUsers();
      if (mounted) {
        final warning = payload['warning']?.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warning?.isNotEmpty == true
              ? warning!
              : (action == 'kick' ? 'تم إنهاء جلسة العضو.' : 'تم تحديث حالة العضو.'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنفيذ الإجراء: $error')),
        );
      }
    }
  }

  Widget _userDirectory() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('دليل الأعضاء وإدارة الحسابات',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 9),
        Row(children: [
          Expanded(child: TextField(
            controller: _userSearch,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'ابحثي بالاسم أو المعرّف العام',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _searchUsers(),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _loadingUsers ? null : _searchUsers,
            icon: _loadingUsers
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
        if (_users.isNotEmpty) ...[
          const SizedBox(height: 8),
          ..._users.map((user) {
            final isBanned = user['is_banned'] == true;
            final name = (user['display_name'] ?? 'عضو همسات').toString();
            final publicId = (user['public_id'] ?? '—').toString();
            return Container(
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: HamsatColors.gold.withValues(alpha: .12)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(name, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                  Text('ID $publicId • ${isBanned ? 'محظور' : 'نشط'}',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(color: isBanned ? Colors.orangeAccent : Colors.white54, fontSize: 11)),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      OutlinedButton(
                        onPressed: () => _moderateUser(user, action: 'moderate', banned: !isBanned),
                        child: Text(isBanned ? 'رفع الحظر' : 'حظر'),
                      ),
                      OutlinedButton(
                        onPressed: () => _moderateUser(user, action: 'kick'),
                        child: const Text('إنهاء الجلسة'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ] else if (!_loadingUsers) ...[
          const SizedBox(height: 8),
          const Text('اكتبي اسم العضو أو معرّفه ثم اضغطي بحث.',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ],
    ),
  );

  Future<void> _searchRoom() async {
    final publicId = int.tryParse(_roomSearch.text.trim().replaceFirst(RegExp(r'^(ROOM-|#)', caseSensitive: false), ''));
    if (publicId == null || publicId <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخلي معرّف الغرفة الرقمي بشكل صحيح.')),
      );
      return;
    }
    if (_loadingRoom) return;
    setState(() => _loadingRoom = true);
    try {
      final room = await HamsatSupabase.client.from('rooms')
          .select('id,public_id,title,owner_id')
          .eq('public_id', publicId)
          .maybeSingle();
      if (room == null) throw Exception('لم يتم العثور على الغرفة.');
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-room-moderation',
        body: {'action': 'list', 'room_id': room['id'].toString()},
      );
      final payload = Map<String, dynamic>.from(response.data as Map);
      final members = List<Map<String, dynamic>>.from(payload['members'] as List? ?? const []);
      if (mounted) {
        setState(() {
          _selectedRoom = Map<String, dynamic>.from(room);
          _roomMembers = members;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تحميل أعضاء الغرفة: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingRoom = false);
    }
  }

  Future<void> _roomMemberAction(
    Map<String, dynamic> member,
    String action,
  ) async {
    final room = _selectedRoom;
    if (room == null) return;
    final profile = member['profile'] is Map
        ? Map<String, dynamic>.from(member['profile'] as Map)
        : <String, dynamic>{};
    final memberName = (profile['display_name'] ?? 'العضو').toString();
    final reasonController = TextEditingController();
    final label = switch (action) {
      'mute' => 'كتم المايك',
      'unmute' => 'إلغاء الكتم',
      _ => 'طرد من الغرفة',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: Text(label, style: const TextStyle(color: HamsatColors.gold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('العضو: $memberName',
            style: const TextStyle(color: Color(0xFFF4E7CC))),
          TextField(
            controller: reasonController,
            maxLength: 300,
            maxLines: 2,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'السبب (اختياري)'),
          ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(label),
          ),
        ],
      ),
    );
    final reason = reasonController.text.trim();
    reasonController.dispose();
    if (confirmed != true) return;
    try {
      final response = await HamsatSupabase.client.functions.invoke(
        'admin-room-moderation',
        body: {
          'action': action,
          'room_id': room['id'].toString(),
          'participant_id': member['user_id'].toString(),
          'reason': reason,
        },
      );
      final payload = response.data is Map
          ? Map<String, dynamic>.from(response.data as Map)
          : <String, dynamic>{};
      await _searchRoom();
      if (mounted) {
        final warning = payload['warning']?.toString();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(warning?.isNotEmpty == true
              ? warning!
              : (action == 'kick' ? 'تم طرد العضو من الغرفة.' : 'تم تحديث حالة المايك.'))),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تعذّر تنفيذ الإجراء: $error')),
        );
      }
    }
  }

  Widget _roomModeration() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('إدارة الغرف والأعضاء',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextField(
            controller: _roomSearch,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'رقم الغرفة (بدون ROOM-)',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _searchRoom(),
          )),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _loadingRoom ? null : _searchRoom,
            icon: _loadingRoom
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search_rounded),
            style: IconButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
        if (_selectedRoom != null) ...[
          const SizedBox(height: 10),
          Text('غرفة ${_selectedRoom!['public_id']} • ${_selectedRoom!['title']}',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
          if (_roomMembers.isEmpty)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('لا يوجد أعضاء متصلون حالياً.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54)),
            ),
          ..._roomMembers.map((member) {
            final profile = member['profile'] is Map
                ? Map<String, dynamic>.from(member['profile'] as Map)
                : <String, dynamic>{};
            final name = (profile['display_name'] ?? 'عضو همسات').toString();
            final publicId = (profile['public_id'] ?? '—').toString();
            final isOwner = member['is_room_owner'] == true;
            final muted = member['muted'] == true;
            final seat = member['seat_no'] == null ? 'مستمع' : 'مقعد ${member['seat_no']}';
            return Container(
              margin: const EdgeInsets.only(top: 7),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: HamsatColors.surfaceDeep,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(name, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                  Text('ID $publicId • $seat${muted ? ' • مكتوم' : ''}',
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  if (!isOwner)
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 6,
                      children: [
                        OutlinedButton(
                          onPressed: () => _roomMemberAction(member, muted ? 'unmute' : 'mute'),
                          child: Text(muted ? 'إلغاء الكتم' : 'كتم المايك'),
                        ),
                        OutlinedButton(
                          onPressed: () => _roomMemberAction(member, 'kick'),
                          child: const Text('طرد'),
                        ),
                      ],
                    )
                  else
                    const Text('مضيفة الغرفة',
                      textAlign: TextAlign.end,
                      style: TextStyle(color: HamsatColors.gold, fontSize: 11)),
                ],
              ),
            );
          }),
        ],
      ],
    ),
  );

  Future<void> _loadAdminOverview() async {
    final client = HamsatSupabase.client;
    for (final table in ['profiles', 'rooms', 'gifts', 'shop_items']) {
      try {
        final response = await client.from(table).select('id').count(CountOption.exact);
        _adminStats[table] = response.count;
      } catch (_) {
        _adminStats[table] = null;
      }
    }
    try {
      final presence = List<Map<String, dynamic>>.from(await client.rpc('get_public_room_presence'));
      _adminStats['live_rooms'] = presence.length;
      _adminStats['live_members'] = presence.fold<int>(0, (sum, item) {
        final count = int.tryParse((item['active_count'] ?? 0).toString()) ?? 0;
        return sum + math.max(0, count);
      });
    } catch (_) {
      _adminStats['live_rooms'] = null;
      _adminStats['live_members'] = null;
    }
  }

  Widget _adminOverview() {
    const metrics = <(String, String)>[
      ('المستخدمون', 'profiles'),
      ('الغرف', 'rooms'),
      ('الهدايا', 'gifts'),
      ('عناصر المتجر', 'shop_items'),
      ('غرف مباشرة', 'live_rooms'),
      ('أعضاء داخل الغرف', 'live_members'),
    ];
    return _adminSectionCard(
      title: 'إحصاءات همسات',
      icon: const Icon(Icons.query_stats_rounded, color: HamsatColors.gold, size: 22),
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 2.8,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: metrics.map((metric) {
          final value = _adminStats[metric.$2];
          return Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: HamsatColors.surfaceDeep,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .12)),
            ),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(value == null ? '—' : value.toString(),
                style: const TextStyle(color: HamsatColors.gold, fontSize: 19, fontWeight: FontWeight.w900)),
              const SizedBox(height: 3),
              Text(metric.$1, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
            ]),
          );
        }).toList(),
      ),
    );
  }
  Future<_AdminData> _load() async {
    final client = HamsatSupabase.client;
    final allowed = await client.rpc('is_admin') == true;
    if (!allowed) throw Exception('هذه الصفحة مخصصة للسوبر أدمن فقط.');
    await _loadGiftItems();
    await _loadAdminCatalog();
    await _loadAdminOverview();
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
          backgroundColor: HamsatColors.surface,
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
              dropdownColor: HamsatColors.surface,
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

  Future<void> _addFinanceEntry() async {
    final amount = TextEditingController();
    final description = TextEditingController();
    String direction = 'income';
    String category = 'verified_topup';
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: const Text('إضافة حركة مالية معلّقة',
            style: TextStyle(color: HamsatColors.gold)),
          content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<String>(
              value: direction, dropdownColor: HamsatColors.surface,
              decoration: const InputDecoration(labelText: 'نوع الحركة'),
              items: const [
                DropdownMenuItem(value: 'income', child: Text('دخل')),
                DropdownMenuItem(value: 'expense', child: Text('مصروف')),
              ],
              onChanged: (v) => setDialogState(() {
                direction = v ?? 'income';
                category = direction == 'income' ? 'verified_topup' : 'operating_expense';
              }),
            ),
            DropdownButtonFormField<String>(
              value: category, dropdownColor: HamsatColors.surface,
              decoration: const InputDecoration(labelText: 'التصنيف'),
              items: (direction == 'income'
                ? const [('verified_topup','شحن مؤكد'),('subscription','اشتراك'),('platform_commission','عمولة المنصة'),('gift_revenue','دخل الهدايا'),('other','أخرى')]
                : const [('refund','استرداد'),('payment_fee','رسوم دفع'),('agency_commission','عمولة وكالة'),('host_share','حصة مضيف'),('operating_expense','مصروف تشغيل'),('marketing_expense','تسويق'),('other','أخرى')])
                .map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2))).toList(),
              onChanged: (v) => setDialogState(() { if (v != null) category = v; }),
            ),
            TextField(controller: amount, keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'المبلغ بالدينار الجزائري')),
            TextField(controller: description, maxLines: 2,
              decoration: const InputDecoration(labelText: 'الوصف / مرجع الإثبات')),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('حفظ كمعلّق')),
          ],
        ),
      ),
    );
    final value = int.tryParse(amount.text.trim());
    if (saved == true) {
      if (value == null || value <= 0 || description.text.trim().isEmpty) {
        _showNotice('أدخلي مبلغًا صحيحًا ووصفًا أو مرجعًا للحركة.');
      } else {
        setState(() => _savingFinanceEntry = true);
        try {
          await HamsatSupabase.client.from('platform_finance_ledger').insert({
            'direction': direction, 'category': category, 'amount_dzd': value,
            'description': description.text.trim(), 'status': 'pending',
          });
          await _loadAdminCatalog();
          _showNotice('أضيفت الحركة كمعلّقة؛ لن تدخل حساب الأرباح قبل تأكيدها.');
        } catch (error) {
          _showNotice('تعذر إضافة الحركة: $error');
        } finally {
          if (mounted) setState(() => _savingFinanceEntry = false);
        }
      }
    }
    amount.dispose();
    description.dispose();
  }

  Future<void> _setFinanceEntryStatus(Map<String, dynamic> entry, String status) async {
    try {
      final payload = <String, dynamic>{'status': status};
      if (status == 'confirmed') payload['confirmed_at'] = DateTime.now().toUtc().toIso8601String();
      if (status == 'reversed') {
        payload['reversed_at'] = DateTime.now().toUtc().toIso8601String();
        payload['reversal_reason'] = 'عكس من لوحة المديرة';
      }
      await HamsatSupabase.client.from('platform_finance_ledger')
        .update(payload).eq('id', entry['id']).eq('status', 'pending');
      await _loadAdminCatalog();
      _showNotice(status == 'confirmed' ? 'تم تأكيد الحركة وإدخالها في الحسابات.' : 'تم عكس الحركة.');
    } catch (error) {
      _showNotice('تعذر تحديث الحركة: $error');
    }
  }

  Future<void> _closeFinanceMonth() async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 0);
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('إقفال الشهر الحالي', style: TextStyle(color: HamsatColors.gold)),
        content: Text('سيتم حساب الحركات المؤكدة فقط من ${_date(start.toIso8601String())} إلى ${_date(end.toIso8601String())}. النتيجة مسودة ولا تعني صرف أي مبلغ.',
          textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حساب المسودة')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final result = await HamsatSupabase.client.rpc('admin_finance_close_period', params: {
        'p_period_start': start.toIso8601String().substring(0,10),
        'p_period_end': end.toIso8601String().substring(0,10),
      });
      await _loadAdminCatalog();
      final data = Map<String, dynamic>.from(result as Map);
      _showNotice('تم حساب مسودة الإقفال: صافي ${data['net_profit_dzd'] ?? 0} دج.');
    } catch (error) {
      _showNotice('تعذر إقفال الشهر: $error');
    }
  }


  Future<void> _setHostPayoutMethodStatus(Map<String, dynamic> method, String status) async {
    try {
      await HamsatSupabase.client.from('host_payout_methods').update({
        'status': status,
        'reviewed_by': HamsatSupabase.client.auth.currentUser?.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', method['id']);
      await _loadAdminCatalog();
      _showNotice(status == 'verified' ? 'تم توثيق وسيلة الاستلام.' : 'تم رفض وسيلة الاستلام.');
    } catch (error) { _showNotice('تعذر تحديث وسيلة الاستلام: $error'); }
  }

  Future<void> _setHostWithdrawalStatus(Map<String, dynamic> request, String status) async {
    String? reference;
    if (status == 'paid') {
      final controller = TextEditingController();
      final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('تأكيد تنفيذ التحويل'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'مرجع التحويل أو رقم العملية')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('تأكيد الدفع')),
        ],
      ));
      if (ok != true || controller.text.trim().isEmpty) return;
      reference = controller.text.trim();
    }
    try {
      final updates = <String, dynamic>{
        'status': status,
        'reviewed_by': HamsatSupabase.client.auth.currentUser?.id,
        'reviewed_at': DateTime.now().toUtc().toIso8601String(),
      };
      if (reference != null) {
        updates['payout_reference'] = reference;
        updates['paid_at'] = DateTime.now().toUtc().toIso8601String();
      }
      await HamsatSupabase.client.from('host_withdrawal_requests').update(updates).eq('id', request['id']);
      await _loadAdminCatalog();
      _showNotice(status == 'paid' ? 'تم تسجيل الدفع بمرجعه.' : 'تم تحديث حالة طلب السحب.');
    } catch (error) { _showNotice('تعذر تحديث طلب السحب: $error'); }
  }

  Widget _adminFinanceManager() {
    final settings = _financeSettings;
    Widget amountCard(String title, String value, IconData icon) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: HamsatColors.surfaceDeep,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: HamsatColors.gold.withValues(alpha: .16))),
        child: Column(children: [
          Icon(icon, color: HamsatColors.gold, size: 20),
          const SizedBox(height: 5),
          Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 10)),
        ]),
      ),
    );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _adminSectionCard(
        title: 'توزيع صافي الأرباح',
        icon: const Icon(Icons.account_balance_wallet_rounded, color: HamsatColors.gold),
        child: settings == null
          ? Text(_financeLoadError ?? 'تعذر تحميل الإعدادات المالية.', style: const TextStyle(color: Colors.orangeAccent))
          : Column(children: [
              Row(children: [
                amountCard('حصة المديرة', '${settings['manager_share_percent']}%', Icons.person),
                const SizedBox(width: 6),
                amountCard('إعادة الاستثمار', '${settings['reinvestment_share_percent']}%', Icons.trending_up),
                const SizedBox(width: 6),
                amountCard('الاحتياطي', '${settings['reserve_share_percent']}%', Icons.savings),
              ]),
              const SizedBox(height: 8),
              const Text('التوزيع من صافي الربح بعد المصروفات والعمولات والاستردادات، وليس من إجمالي الشحن.',
                textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white60, fontSize: 11)),
            ]),
      ),
      const SizedBox(height: 10),
      _adminSectionCard(
        title: 'العملات وأسعار الصرف',
        icon: const Icon(Icons.currency_exchange_rounded, color: HamsatColors.gold),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('$_financeCurrencyCount عملة معاملات نشطة • $_financeCountryCount ربط دولة/عملة • الأساس المحاسبي DZD',
            textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(_financeRateCount == 0
            ? 'لا توجد أسعار صرف محفوظة حالياً. التحويلات الدولية تبقى غير متاحة حتى ربط مصدر موثوق.'
            : 'آخر أسعار محفوظة: $_financeRateCount (من الأحدث إلى الأقدم)',
            textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          if (_financeRates.isNotEmpty) ...[
            const SizedBox(height: 9),
            ..._financeRates.map((rate) {
              final fetched = DateTime.tryParse((rate['fetched_at'] ?? '').toString())?.toLocal();
              final effective = DateTime.tryParse((rate['effective_at'] ?? '').toString())?.toLocal();
              final fetchedLabel = fetched == null ? 'وقت الجلب غير متاح' : _dateTimeLabel(fetched);
              final effectiveLabel = effective == null ? 'تاريخ السريان غير متاح' : _dateTimeLabel(effective);
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
                decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(9)),
                child: Row(textDirection: TextDirection.rtl, children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(rate['currency_code'].toString() + ' / ' + rate['base_currency_code'].toString(),
                      style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 11)),
                    Text('المصدر: ' + (rate['source'] ?? 'غير محدد').toString() + ' • ' + (rate['is_manual'] == true ? 'إدخال يدوي' : 'مصدر آلي'),
                      style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    Text('سريان: ' + effectiveLabel + ' • جلب: ' + fetchedLabel,
                      style: const TextStyle(color: Colors.white54, fontSize: 9)),
                  ])),
                  Text((rate['rate'] ?? '—').toString(),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 12)),
                ]),
              );
            }),
          ],
        ]),
      ),
      const SizedBox(height: 10),
      _adminSectionCard(
        title: 'طلبات سحب المضيفين ووسائل الاستلام',
        icon: const Icon(Icons.outbox_rounded, color: HamsatColors.gold),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('وسائل الاستلام الجديدة', textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          if (_hostPayoutMethods.isEmpty)
            const Text('لا توجد وسائل استلام مسجلة.', style: TextStyle(color: Colors.white54))
          else ..._hostPayoutMethods.map((m) => Container(
            margin: const EdgeInsets.only(top: 7), padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${m['method_label']} • ${m['country_code']} • ${m['currency_code']}',
                textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              Text('المستخدم: ${m['user_id']} • ${m['account_holder']}',
                style: const TextStyle(color: Colors.white54, fontSize: 10)),
              Text('بيانات الاستلام: ${m['destination_details']}',
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
              Text('الحالة: ${m['status']}', style: const TextStyle(color: HamsatColors.gold, fontSize: 10)),
              if (m['status'] == 'pending') Wrap(spacing: 6, children: [
                TextButton(onPressed: () => _setHostPayoutMethodStatus(m, 'verified'), child: const Text('توثيق')),
                TextButton(onPressed: () => _setHostPayoutMethodStatus(m, 'rejected'), child: const Text('رفض')),
              ]),
            ]),
          )),
          const Divider(color: Colors.white12),
          const Text('طلبات السحب', textDirection: TextDirection.rtl,
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          if (_hostWithdrawals.isEmpty)
            const Text('لا توجد طلبات سحب.', style: TextStyle(color: Colors.white54))
          else ..._hostWithdrawals.map((r) => Container(
            margin: const EdgeInsets.only(top: 7), padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(10)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('${r['amount_usd']} USD → ${r['payout_currency_code']}',
                style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
              Text('المستخدم: ${r['user_id']} • الطلب #${r['id']} • ${r['status']}',
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
              if (['pending','reviewing'].contains(r['status'])) Wrap(spacing: 6, children: [
                TextButton(onPressed: () => _setHostWithdrawalStatus(r, 'approved'), child: const Text('اعتماد')),
                TextButton(onPressed: () => _setHostWithdrawalStatus(r, 'rejected'), child: const Text('رفض')),
              ]),
              if (['approved','processing'].contains(r['status'])) Wrap(spacing: 6, children: [
                TextButton(onPressed: () => _setHostWithdrawalStatus(r, 'processing'), child: const Text('قيد التحويل')),
                FilledButton.tonal(onPressed: () => _setHostWithdrawalStatus(r, 'paid'), child: const Text('تسجيل الدفع')),
              ]),
            ]),
          )),
        ]),
      ),
      const SizedBox(height: 10),
      _adminSectionCard(
        title: 'سجل الحركات المالية',
        icon: const Icon(Icons.receipt_long_rounded, color: HamsatColors.gold),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(onPressed: _savingFinanceEntry ? null : _addFinanceEntry,
            icon: const Icon(Icons.add), label: const Text('إضافة دخل أو مصروف')),
          const SizedBox(height: 8),
          if (_financeLedger.isEmpty)
            const Text('لا توجد حركات مالية مسجلة بعد.', style: TextStyle(color: Colors.white54))
          else
            ..._financeLedger.map((entry) {
              final pending = entry['status'] == 'pending';
              final income = entry['direction'] == 'income';
              return Container(
                margin: const EdgeInsets.only(bottom: 7), padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(10)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(income ? Icons.south_west : Icons.north_east,
                      color: income ? Colors.greenAccent : Colors.orangeAccent, size: 17),
                    const SizedBox(width: 6),
                    Expanded(child: Text(entry['description'].toString(), textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
                    Text('${entry['original_amount'] ?? entry['amount_dzd']} ${entry['currency_code'] ?? 'DZD'}', style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
                  ]),
                  Text('${entry['category']} • ${entry['status']} • ${_date(entry['occurred_at']?.toString())}',
                    textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                  if (pending) Wrap(spacing: 7, children: [
                    TextButton(onPressed: () => _setFinanceEntryStatus(entry, 'confirmed'), child: const Text('تأكيد الإثبات')),
                    TextButton(onPressed: () => _setFinanceEntryStatus(entry, 'reversed'), child: const Text('إلغاء الحركة')),
                  ]),
                ]),
              );
            }),
        ]),
      ),
      const SizedBox(height: 10),
      _adminSectionCard(
        title: 'الإقفالات الشهرية',
        icon: const Icon(Icons.calendar_month_rounded, color: HamsatColors.gold),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          FilledButton.icon(onPressed: _closeFinanceMonth,
            icon: const Icon(Icons.calculate_rounded), label: const Text('حساب مسودة الشهر الحالي')),
          const SizedBox(height: 8),
          if (_financeClosings.isEmpty)
            const Text('لا توجد إقفالات محفوظة.', style: TextStyle(color: Colors.white54))
          else
            ..._financeClosings.map((row) => ListTile(
              dense: true,
              title: Text('${_date(row['period_start']?.toString())} — ${_date(row['period_end']?.toString())}',
                style: const TextStyle(color: Colors.white)),
              subtitle: Text('الصافي: ${row['net_profit_dzd']} دج • المديرة: ${row['manager_amount_dzd']} دج • إعادة الاستثمار: ${row['reinvestment_amount_dzd']} دج • الاحتياطي: ${row['reserve_amount_dzd']} دج',
                style: const TextStyle(color: Colors.white60, fontSize: 10)),
              trailing: Text(row['status'].toString(), style: const TextStyle(color: HamsatColors.gold, fontSize: 10)),
            )),
        ]),
      ),
    ]);
  }

  Widget _adminNavigation() {
    const groups = <(String, List<(String, String, IconData)>)>[
      ('الرئيسية', [
        ('overview', 'لوحة المؤشرات', Icons.dashboard_rounded),
      ]),
      ('إدارة المحتوى والتجربة', [
        ('catalog', 'المتجر والإطارات والشحن', Icons.inventory_2_rounded),
        ('gifts', 'الهدايا والعناصر', Icons.card_giftcard_rounded),
        ('rooms', 'الغرف والألعاب والقنبلة', Icons.meeting_room_rounded),
      ]),
      ('الأعضاء والتشغيل', [
        ('moderation', 'الأعضاء والإشراف والبلاغات', Icons.shield_rounded),
        ('agency', 'الوكالات والصلاحيات', Icons.apartment_rounded),
        ('finance', 'المالية والتقارير', Icons.account_balance_wallet_rounded),
      ]),
      ('الأمان والمتابعة', [
        ('logs', 'السجلات والمتابعة', Icons.history_rounded),
      ]),
    ];
    final availableWidth = MediaQuery.sizeOf(context).width - 62;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF302315), Color(0xFF17120D)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsetsDirectional.only(start: 3, bottom: 10),
            child: Text('مركز إدارة همسات', textDirection: TextDirection.rtl,
              style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 15,
                fontWeight: FontWeight.w900)),
          ),
          for (final group in groups) ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 3, top: 7, bottom: 7),
              child: Row(
                children: [
                  Container(width: 3, height: 15,
                    decoration: BoxDecoration(color: HamsatColors.gold,
                      borderRadius: BorderRadius.circular(4))),
                  const SizedBox(width: 7),
                  Text(group.$1, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Color(0xFFD9BD82),
                      fontSize: 11, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
            Wrap(
              textDirection: TextDirection.rtl,
              spacing: 7,
              runSpacing: 7,
              children: group.$2.map((section) {
                final selected = _activeAdminSection == section.$1;
                return SizedBox(
                  width: (availableWidth - 7) / 2,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () => setState(() => _activeAdminSection = section.$1),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 58,
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [Color(0xFFF3C45C), Color(0xFFC58A24)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : const LinearGradient(
                                  colors: [Color(0xFF3A2A19), Color(0xFF1D160E)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: HamsatColors.gold.withValues(alpha: selected ? .95 : .3),
                            width: selected ? 1.4 : .8,
                          ),
                          boxShadow: selected
                              ? [BoxShadow(color: HamsatColors.gold.withValues(alpha: .14),
                                  blurRadius: 9, offset: const Offset(0, 2))]
                              : const [],
                        ),
                        child: Row(
                          textDirection: TextDirection.rtl,
                          children: [
                            Icon(section.$3, size: 22,
                              color: selected ? const Color(0xFF211709) : HamsatColors.gold),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(section.$2, maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  color: selected ? const Color(0xFF211709) : const Color(0xFFF4E7CC),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                  height: 1.15,
                                )),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _adminReports(_AdminData data) => _adminSectionCard(
    title: 'بلاغات الأعضاء والغرف',
    icon: const Icon(Icons.flag_rounded, color: HamsatColors.gold, size: 22),
    child: data.reports.isEmpty
      ? const Padding(padding: EdgeInsets.all(18),
          child: Center(child: Text('لا توجد بلاغات', style: TextStyle(color: Colors.white54))))
      : Column(children: data.reports.map((r) {
          final reporter = r['reporter'] as Map<String, dynamic>?;
          final subject = r['subject'] as Map<String, dynamic>?;
          final target = subject == null ? 'بلاغ غرفة: ${r['room_id']}' :
            'المستخدم: ${subject['display_name']} • ID ${subject['public_id']}';
          return Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: HamsatColors.surfaceDeep,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .12))),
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
        }).toList()),
  );

  Widget _adminLogins(_AdminData data) => _adminSectionCard(
    title: 'آخر تسجيلات الدخول',
    icon: const Icon(Icons.login_rounded, color: HamsatColors.gold, size: 22),
    child: data.logins.isEmpty
      ? const Padding(padding: EdgeInsets.all(16),
          child: Text('لا توجد تسجيلات دخول متاحة.', style: TextStyle(color: Colors.white54)))
      : Column(children: data.logins.map((row) => ListTile(
          dense: true,
          leading: const Icon(Icons.login_rounded, color: HamsatColors.gold),
          title: Text((row['display_name'] ?? 'عضو').toString(),
            style: const TextStyle(color: Color(0xFFF4E7CC))),
          subtitle: Text('ID ${row['public_id']} • ${_date(row['signed_in_at']?.toString())}',
            style: const TextStyle(color: Colors.white54, fontSize: 10)),
        )).toList()),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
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
            padding: const EdgeInsets.all(14),
            children: [
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
                ),
                child: Row(children: [
                  const HamsatSvgIcon(name: 'castle', size: 30),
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
              const SizedBox(height: 12),
              if (_catalogLoadErrors.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF392514),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.orangeAccent.withValues(alpha: .55)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('تعذر تحميل بعض أقسام الإدارة', textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    ..._catalogLoadErrors.entries.map((entry) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text('• ${entry.key}: ${entry.value}', textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Colors.white70, fontSize: 10)),
                    )),
                  ]),
                ),
              ],
              _adminNavigation(),
              const SizedBox(height: 14),
              if (_activeAdminSection == 'overview') ...[
                _adminOverview(),
              ] else if (_activeAdminSection == 'catalog') ...[
                _adminCatalogManager(),
                const SizedBox(height: 12),
                _adminTopupManager(),
              ] else if (_activeAdminSection == 'gifts') ...[
                // Keep gifting operations separate from catalog maintenance.
                // The catalog itself is managed only in the catalog section.
                _adminItemGiftGrant(),
              ] else if (_activeAdminSection == 'rooms') ...[
                _adminRoomSystems(),
                const SizedBox(height: 12),
                _roomModeration(),
              ] else if (_activeAdminSection == 'moderation') ...[
                _adminMomentModeration(),
                const SizedBox(height: 12),
                _userDirectory(),
                const SizedBox(height: 12),
                _adminReports(data),
              ] else if (_activeAdminSection == 'agency') ...[
                _adminAgencyManager(),
                const SizedBox(height: 12),
                _adminStaffManager(),
              ] else if (_activeAdminSection == 'finance') ...[
                _adminFinanceManager(),
              ] else if (_activeAdminSection == 'logs') ...[
                _adminOperationsHistory(),
                const SizedBox(height: 12),
                _adminLogins(data),
              ],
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

  String _dateTimeLabel(DateTime date) =>
      _date(date.toIso8601String()) + ' ' + date.hour.toString().padLeft(2, '0') + ':' + date.minute.toString().padLeft(2, '0');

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
