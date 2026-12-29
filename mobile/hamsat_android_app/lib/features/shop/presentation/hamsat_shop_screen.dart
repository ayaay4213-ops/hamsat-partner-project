import 'package:flutter/material.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatShopScreen extends StatefulWidget {
  const HamsatShopScreen({super.key});
  @override
  State<HamsatShopScreen> createState() => _HamsatShopScreenState();
}

class _HamsatShopScreenState extends State<HamsatShopScreen> {
  late Future<_ShopData> _data;
  final Set<String> _busyItems = {};
  String _selectedCategory = 'الكل';

  static const _equippableTypes = {
    'frame','profile_frame','entrance','chat_bubble','special_id',
    'sound_frame','voice_wave','emoji_pack',
  };

  @override
  void initState() {
    super.initState();
    _data = _load().timeout(const Duration(seconds: 25));
  }

  Future<_ShopData> _load() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final items = List<Map<String, dynamic>>.from(await client
      .from('shop_items')
      .select('id,name,item_type,price,rarity,description,image_url,animation_url,duration_days')
      .eq('active', true)
      .order('price'));
    final inventory = List<Map<String, dynamic>>.from(await client
      .from('user_inventory')
      .select('item_id,expires_at')
      .eq('user_id', user.id));
    final profile = await client.from('profiles')
      .select('equipped_frame_id,equipped_profile_frame_id,equipped_entrance_id,equipped_bubble_id,equipped_special_id,equipped_sound_frame_id,equipped_voice_wave_id,equipped_emoji_pack_id')
      .eq('id', user.id)
      .maybeSingle();
    final equippedColumns = <String, String>{
      'frame': 'equipped_frame_id',
      'profile_frame': 'equipped_profile_frame_id',
      'entrance': 'equipped_entrance_id',
      'chat_bubble': 'equipped_bubble_id',
      'special_id': 'equipped_special_id',
      'sound_frame': 'equipped_sound_frame_id',
      'voice_wave': 'equipped_voice_wave_id',
      'emoji_pack': 'equipped_emoji_pack_id',
    };
    final equippedIds = <String, String>{
      for (final entry in equippedColumns.entries)
        if (profile?[entry.value] != null)
          entry.key: profile![entry.value].toString(),
    };
    final now = DateTime.now().toUtc();
    final owned = <String>{};
    for (final row in inventory) {
      final expiry = DateTime.tryParse(row['expires_at']?.toString() ?? '');
      if (expiry == null || expiry.isAfter(now)) owned.add(row['item_id'].toString());
    }
    return _ShopData(items: items, ownedIds: owned, equippedIds: equippedIds);
  }

  Future<void> _refresh() async {
    final next = _load().timeout(const Duration(seconds: 25));
    setState(() => _data = next);
    await next;
  }

  Future<void> _buy(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    if (_busyItems.contains(id)) return;
    setState(() => _busyItems.add(id));
    try {
      final result = await HamsatSupabase.client.rpc('purchase_shop_item', params: {
        'p_item_id': id,
      });
      await _refresh();
      if (mounted) {
        final data = Map<String, dynamic>.from(result as Map);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(data['owned'] == true ? 'هذا العنصر موجود في مقتنياتك.' : 'تم شراء العنصر بنجاح.')));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إتمام الشراء: $error')));
    } finally {
      if (mounted) setState(() => _busyItems.remove(id));
    }
  }

  Future<void> _equip(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    final type = item['item_type'].toString();
    if (!_equippableTypes.contains(type) || _busyItems.contains(id)) return;
    setState(() => _busyItems.add(id));
    try {
      await HamsatSupabase.client.rpc('equip_shop_item', params: {'p_item_id': id});
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تجهيز العنصر في حسابك.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تجهيز العنصر: $error')));
    } finally {
      if (mounted) setState(() => _busyItems.remove(id));
    }
  }

  Future<void> _unequip(Map<String, dynamic> item) async {
    final id = item['id'].toString();
    final type = item['item_type'].toString();
    if (!_equippableTypes.contains(type) || _busyItems.contains(id)) return;
    setState(() => _busyItems.add(id));
    try {
      await HamsatSupabase.client.rpc('unequip_shop_item', params: {'p_item_type': type});
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إلغاء تجهيز العنصر.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إلغاء التجهيز: $error')));
    } finally {
      if (mounted) setState(() => _busyItems.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('متجر همسات'),
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_ShopData>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) return ListView(children: [
            const SizedBox(height: 100),
            Center(child: Text('تعذر تحميل المتجر\n${snapshot.error}',
              textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          ]);
          final data = snapshot.data!;
          if (data.items.isEmpty) return const Center(child: Text('المتجر فارغ حالياً',
            style: TextStyle(color: Colors.white54)));
          final categories = <String, Set<String>>{
            'الكل': <String>{},
            'الإطارات': {'frame', 'profile_frame'},
            'المداخل': {'entrance'},
            'الخلفيات': {'background', 'room_background'},
            'فقاعات الدردشة': {'chat_bubble'},
            'المؤثرات': {'sound_frame', 'voice_wave'},
            'معرّفات مميزة': {'special_id'},
            'الإيموجي': {'emoji_pack'},
          };
          final allowedTypes = categories[_selectedCategory] ?? <String>{};
          final visibleItems = _selectedCategory == 'الكل'
              ? data.items
              : data.items.where((item) => allowedTypes.contains(item['item_type']?.toString())).toList();
          return Column(
            children: [
              SizedBox(
                height: 54,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  children: categories.keys.map((category) {
                    final selected = _selectedCategory == category;
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(category),
                        selected: selected,
                        onSelected: (_) => setState(() => _selectedCategory = category),
                        selectedColor: HamsatColors.gold,
                        backgroundColor: HamsatColors.surfaceDeep,
                        labelStyle: TextStyle(
                          color: selected ? const Color(0xFF171109) : HamsatColors.gold,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(color: HamsatColors.gold.withValues(alpha: .35)),
                      ),
                    );
                  }).toList(),
                ),
              ),
              Expanded(
                child: visibleItems.isEmpty
                  ? Center(child: Text('لا توجد عناصر في هذا القسم حالياً',
                      style: TextStyle(color: Colors.white54)))
                  : GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 11,
              childAspectRatio: .70,
            ),
            itemCount: visibleItems.length,
            itemBuilder: (context, index) {
              final item = visibleItems[index];
              final id = item['id'].toString();
              final owned = data.ownedIds.contains(id);
              final type = item['item_type'].toString();
              final equipable = _equippableTypes.contains(type);
              final equipped = data.equippedIds[type] == id;
              final busy = _busyItems.contains(id);
              final image = item['image_url']?.toString();
              return Container(
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .20)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                    child: Stack(fit: StackFit.expand, children: [
                      image != null && image.isNotEmpty
                        ? Image.network(image, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _placeholder(item))
                        : _placeholder(item),
                      if (type == 'frame' || type == 'profile_frame' || type == 'entrance')
                        const IgnorePointer(child: _ShopPreviewGlow()),
                    ]),
                  )),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Text(item['name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                      const SizedBox(height: 3),
                      Text('${item['price']} • ${item['rarity']}',
                        style: const TextStyle(color: HamsatColors.gold, fontSize: 11)),
                      const SizedBox(height: 7),
                      if (owned && equipable && equipped)
                        OutlinedButton(
                          onPressed: busy ? null : () => _unequip(item),
                          child: Text(busy ? '...' : 'إلغاء التجهيز'),
                        )
                      else if (owned && equipable)
                        OutlinedButton(
                          onPressed: busy ? null : () => _equip(item),
                          child: Text(busy ? '...' : 'تجهيز'),
                        )
                      else if (owned)
                        const Text('في مقتنياتك', textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white54, fontSize: 11))
                      else
                        FilledButton(
                          onPressed: busy ? null : () => _buy(item),
                          style: FilledButton.styleFrom(
                            backgroundColor: HamsatColors.gold,
                            foregroundColor: const Color(0xFF171109),
                          ),
                          child: Text(busy ? 'جارٍ التنفيذ...' : 'شراء'),
                        ),
                    ]),
                  ),
                ]),
              );
            },
          ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _placeholder(Map<String, dynamic> item) => Container(
    color: HamsatColors.surfaceDeep,
    child: Center(child: item['item_type'] == 'entrance'
      ? const HamsatSvgIcon(name: 'vehicle', size: 42)
      : const HamsatSvgIcon(name: 'bag', size: 42)),
  );
}

class _ShopData {
  const _ShopData({
    required this.items,
    required this.ownedIds,
    required this.equippedIds,
  });
  final List<Map<String, dynamic>> items;
  final Set<String> ownedIds;
  final Map<String, String> equippedIds;
}


class _ShopPreviewGlow extends StatefulWidget {
  const _ShopPreviewGlow();

  @override
  State<_ShopPreviewGlow> createState() => _ShopPreviewGlowState();
}

class _ShopPreviewGlowState extends State<_ShopPreviewGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 2600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final phase = _controller.value;
      return Stack(children: [
        DecoratedBox(decoration: BoxDecoration(
          border: Border.all(
            color: HamsatColors.gold.withValues(alpha: .30 + .35 * (1 - (phase - .5).abs() * 2)),
            width: 1.5,
          ),
          boxShadow: [BoxShadow(
            color: HamsatColors.gold.withValues(alpha: .10 + .12 * (1 - (phase - .5).abs() * 2)),
            blurRadius: 15, spreadRadius: 1,
          )],
        )),
        Positioned(
          left: -90 + phase * 260,
          top: 0,
          bottom: 0,
          width: 55,
          child: Transform.rotate(
            angle: -.28,
            child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                HamsatColors.gold.withValues(alpha: .02),
                HamsatColors.gold.withValues(alpha: .25),
                Colors.transparent,
              ]),
            )),
          ),
        ),
      ]);
    },
  );
}
