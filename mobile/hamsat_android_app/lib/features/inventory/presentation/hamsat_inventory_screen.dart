import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatInventoryScreen extends StatefulWidget {
  const HamsatInventoryScreen({super.key});

  @override
  State<HamsatInventoryScreen> createState() => _HamsatInventoryScreenState();
}

class _HamsatInventoryScreenState extends State<HamsatInventoryScreen> {
  late Future<_InventoryData> _data;
  final Set<String> _busy = {};

  static const _equippedColumns = <String, String>{
    'frame': 'equipped_frame_id',
    'profile_frame': 'equipped_profile_frame_id',
    'entrance': 'equipped_entrance_id',
    'chat_bubble': 'equipped_bubble_id',
    'special_id': 'equipped_special_id',
    'sound_frame': 'equipped_sound_frame_id',
    'voice_wave': 'equipped_voice_wave_id',
    'emoji_pack': 'equipped_emoji_pack_id',
  };

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<_InventoryData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final rows = await client.from('user_inventory')
      .select('item_id,purchased_at,expires_at,shop_items(id,name,item_type,rarity,description,image_url,animation_url,duration_days)')
      .eq('user_id', user.id)
      .order('purchased_at', ascending: false);
    final profile = await client.from('profiles')
      .select(_equippedColumns.values.join(','))
      .eq('id', user.id).maybeSingle();
    final equipped = <String, String>{
      for (final entry in _equippedColumns.entries)
        if (profile?[entry.value] != null) entry.key: profile![entry.value].toString(),
    };
    final now = DateTime.now().toUtc();
    final items = <Map<String, dynamic>>[];
    for (final row in rows) {
      final item = row['shop_items'];
      if (item is! Map) continue;
      final value = Map<String, dynamic>.from(item);
      value['purchased_at'] = row['purchased_at'];
      value['expires_at'] = row['expires_at'];
      final expiry = DateTime.tryParse(row['expires_at']?.toString() ?? '');
      value['expired'] = expiry != null && !expiry.isAfter(now);
      value['equipped'] = equipped[value['item_type']] == value['id']?.toString();
      items.add(value);
    }
    return _InventoryData(items: items);
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _data = next);
    await next;
  }

  Future<void> _toggleEquip(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    final type = item['item_type'].toString();
    if (!_equippedColumns.containsKey(type) || item['expired'] == true || _busy.contains(id)) return;
    setState(() => _busy.add(id));
    try {
      if (item['equipped'] == true) {
        await HamsatSupabase.client.rpc('unequip_shop_item', params: {'p_item_type': type});
      } else {
        await HamsatSupabase.client.rpc('equip_shop_item', params: {'p_item_id': id});
      }
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(item['equipped'] == true ? 'تم إلغاء تجهيز العنصر.' : 'تم تجهيز العنصر.'),
        ));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذّر تحديث المقتنيات: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('مقتنياتي'),
      backgroundColor: HamsatColors.background,
      foregroundColor: const Color(0xFFF4E7CC),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_InventoryData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 90),
              Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذّر تحميل مقتنياتك\n${snapshot.error}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              )),
            ]);
          }
          final items = snapshot.data!.items;
          if (items.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 110),
              Icon(Icons.inventory_2_outlined, color: HamsatColors.gold, size: 48),
              SizedBox(height: 12),
              Center(child: Text('لا توجد مقتنيات في حسابك حالياً.',
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 16))),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, index) {
              final item = items[index];
              final expired = item['expired'] == true;
              final equipped = item['equipped'] == true;
              final image = item['image_url']?.toString();
              final type = item['item_type']?.toString() ?? '';
              final canEquip = _equippedColumns.containsKey(type) && !expired;
              final busy = _busy.contains(item['id'].toString());
              return Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: equipped
                    ? HamsatColors.gold.withValues(alpha: .45)
                    : Colors.white.withValues(alpha: .07)),
                ),
                child: Row(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(11),
                    child: SizedBox(
                      width: 62, height: 62,
                      child: image != null && image.isNotEmpty
                        ? Image.network(image, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, color: HamsatColors.gold))
                        : const ColoredBox(color: Color(0xFF49351C),
                            child: Icon(Icons.card_giftcard, color: HamsatColors.gold)),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text((item['name'] ?? 'عنصر').toString(),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                    Text(type, style: const TextStyle(color: Colors.white54, fontSize: 10)),
                    Text(expired ? 'انتهت الصلاحية' : equipped ? 'مجهّز حالياً' : 'ضمن مقتنياتك',
                      style: TextStyle(color: expired ? Colors.redAccent : equipped ? HamsatColors.gold : Colors.white54, fontSize: 11)),
                  ])),
                  if (canEquip)
                    OutlinedButton(
                      onPressed: busy ? null : () => _toggleEquip(item),
                      child: busy
                        ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(equipped ? 'إلغاء' : 'تجهيز'),
                    ),
                ]),
              );
            },
          );
        },
      ),
    ),
  );
}

class _InventoryData {
  const _InventoryData({required this.items});
  final List<Map<String, dynamic>> items;
}
