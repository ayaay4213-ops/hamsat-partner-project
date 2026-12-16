import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import '../../theme/hamsat_original_assets.dart';
import '../gifts/gifts_screen.dart';
import '../messages/inbox_screen.dart';
import '../moments/moments_screen.dart';
import '../notifications/notifications_screen.dart';
import '../people/people_screen.dart';
import '../agencies/agencies_screen.dart';
import '../safety/safety_feedback_screen.dart';
import '../wallet/store_screen.dart';
import '../../services/hamsat_supabase.dart';
import '../admin/staff_tools_screen.dart';
import '../people/blocked_users_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.balance,
    required this.onEdit,
    required this.onSignOut,
  });

  final Map<String, dynamic> profile;
  final num balance;
  final VoidCallback onEdit;
  final VoidCallback onSignOut;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final rawName = profile['display_name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'عضو همسات' : rawName;
    final handle = profile['safe_handle']?.toString() ?? 'member';
    final avatar = profile['avatar_url']?.toString();
    final cover = profile['cover_url']?.toString();
    final publicId = profile['public_id'];
    final vip = (profile['vip_level'] as num?)?.toInt() ?? 0;
    final wealth = (profile['wealth_level'] as num?)?.toInt() ?? 1;
    final charisma = (profile['charisma_level'] as num?)?.toInt() ?? 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('خاصتي'),
        actions: [
          IconButton(
            tooltip: 'تعديل الملف الشخصي',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 26),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            decoration: BoxDecoration(
              color: HamsatApp.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: HamsatApp.gold.withValues(alpha: .25)),
              image: cover != null && cover.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(cover),
                      fit: BoxFit.cover,
                      colorFilter: const ColorFilter.mode(
                        Color(0x99000000),
                        BlendMode.darken,
                      ),
                    )
                  : null,
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: HamsatApp.teal,
                  backgroundImage: avatar != null && avatar.isNotEmpty
                      ? NetworkImage(avatar)
                      : null,
                  child: avatar == null || avatar.isEmpty
                      ? Text(
                          name.characters.first,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '@$handle',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(color: HamsatApp.teal, fontSize: 13),
                ),
                if (publicId != null) ...[
                  const SizedBox(height: 5),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: publicId.toString()),
                      );
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('تم نسخ HAMSAT ID')),
                        );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .22),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.copy,
                            size: 13,
                            color: HamsatApp.gold,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'HAMSAT-${publicId.toString().padLeft(6, '0')}',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if ((profile['bio'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(profile['bio'].toString(), textAlign: TextAlign.center),
                ],
                if ((profile['country'] ?? '')
                    .toString()
                    .trim()
                    .isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    profile['country'].toString(),
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _LevelChip(label: 'VIP', value: vip),
                    _LevelChip(label: 'الثروة', value: wealth),
                    _LevelChip(label: 'الكاريزما', value: charisma),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _ProfileInsights(profileId: profile['id']?.toString()),
          const SizedBox(height: 14),
          _EquippedCosmetics(profile: profile),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _CurrencyTile(
                  label: 'COINS · العملات',
                  value: balance.toString(),
                  assetPath:
                      'assets/me-page/الكوينزات Picsart_26-12-10_10-07-15-879.png',
                  onTap: () => _open(context, const WalletScreen()),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _CurrencyTile(
                  label: 'DIAMONDS · الماسات',
                  value: 'غير مفعّل',
                  assetPath:
                      'assets/me-page/الماس Picsart_26-12-10_10-07-00-638.png',
                  onTap: () => _open(context, const WalletScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'مستويات همسات',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _LevelCard(
                  label: 'الكاريزما',
                  value: charisma,
                  icon: Icons.auto_awesome,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LevelCard(
                  label: 'الثروة',
                  value: wealth,
                  icon: Icons.diamond_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _LevelCard(
                  label: 'VIP',
                  value: vip,
                  icon: Icons.workspace_premium_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'الخدمات والأدوات',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.02,
            children: [
              _ProfileAction(
                icon: Icons.business_outlined,
                label: 'الوكالة',
                assetPath:
                    'assets/me-page/الوكالة Picsart_26-12-09_22-55-29-948.png',
                onTap: () => _open(context, const AgenciesScreen()),
              ),
              _ProfileAction(
                icon: Icons.person_add_alt_1,
                label: 'دعوة مستخدم',
                assetPath:
                    'assets/me-page/دعوة مستخدم Picsart_26-12-09_22-55-52-106.png',
                onTap: () => _open(context, const PeopleScreen()),
              ),
              _ProfileAction(
                icon: Icons.storefront_outlined,
                label: 'المتجر',
                assetPath:
                    'assets/me-page/متجر Picsart_26-12-09_22-56-29-157.png',
                onTap: () => _open(context, const StoreScreen(initialTab: 0)),
              ),
              _ProfileAction(
                icon: Icons.backpack_outlined,
                label: 'الحقيبة',
                assetPath:
                    'assets/me-page/الحقيبة Picsart_26-12-09_22-57-00-965.png',
                onTap: () => _open(context, const StoreScreen(initialTab: 1)),
              ),
              _ProfileAction(
                icon: Icons.card_giftcard,
                label: 'الهدايا',
                onTap: () => _open(context, const GiftsScreen()),
              ),
              _ProfileAction(
                icon: Icons.auto_awesome_outlined,
                label: 'لحظاتي',
                assetPath:
                    'assets/me-page/لحظات Picsart_26-12-10_23-57-39-226.png',
                onTap: () => _open(context, const MomentsScreen()),
              ),
              _ProfileAction(
                icon: Icons.chat_bubble_outline,
                label: 'الرسائل',
                assetPath:
                    'assets/me-page/الرسائل Picsart_26-12-10_23-53-27-218.png',
                onTap: () => _open(context, const InboxScreen()),
              ),
              _ProfileAction(
                icon: Icons.notifications_none,
                label: 'الإشعارات',
                onTap: () => _open(context, const NotificationsScreen()),
              ),
              _ProfileAction(
                icon: Icons.shield_outlined,
                label: 'الأمان والدعم',
                onTap: () => _open(context, const SafetyFeedbackScreen()),
              ),
              _ProfileAction(
                icon: Icons.block_outlined,
                label: 'المحظورون',
                onTap: () => _open(context, const BlockedUsersScreen()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _StaffToolsShortcut(),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: const BorderSide(color: Colors.white24),
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 7),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: HamsatApp.gold.withValues(alpha: .18)),
    ),
    child: Column(
      children: [
        Icon(icon, color: HamsatApp.gold, size: 25),
        const SizedBox(height: 7),
        Text(
          '$value',
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: HamsatApp.gold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.white70),
        ),
      ],
    ),
  );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0x332D8C82),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: HamsatApp.teal.withValues(alpha: .4)),
    ),
    child: Text(
      '$label $value',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _CurrencyTile extends StatelessWidget {
  const _CurrencyTile({
    required this.label,
    required this.value,
    required this.assetPath,
    this.enabled = true,
    this.onTap,
  });

  final String label;
  final String value;
  final String assetPath;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tile = Container(
      constraints: const BoxConstraints(minHeight: 108),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: HamsatApp.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: HamsatApp.gold.withValues(alpha: enabled ? .28 : .12),
        ),
      ),
      child: Row(
        children: [
          HamsatOriginalAssetImage(
            path: assetPath,
            width: 42,
            height: 42,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: enabled ? HamsatApp.gold : Colors.white54,
                    fontSize: enabled ? 17 : 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (!enabled)
                  const Text(
                    'بانتظار اعتماد نظام الماس',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white38, fontSize: 9),
                  ),
              ],
            ),
          ),
          if (enabled)
            const Icon(Icons.chevron_left, color: Colors.white54, size: 22),
        ],
      ),
    );

    return Opacity(
      opacity: enabled ? 1 : .78,
      child: enabled
          ? Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(17),
                child: tile,
              ),
            )
          : tile,
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.assetPath,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? assetPath;

  @override
  Widget build(BuildContext context) => Material(
    color: HamsatApp.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (assetPath != null)
            HamsatOriginalAssetImage(
              path: assetPath!,
              width: 38,
              height: 38,
              fit: BoxFit.contain,
            )
          else
            Icon(icon, color: HamsatApp.gold, size: 28),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileInsights extends StatefulWidget {
  const _ProfileInsights({this.profileId});
  final String? profileId;
  @override
  State<_ProfileInsights> createState() => _ProfileInsightsState();
}

class _ProfileInsightsState extends State<_ProfileInsights> {
  late Future<Map<String, dynamic>> _load;

  @override
  void initState() {
    super.initState();
    _load = _fetch();
  }

  Future<Map<String, dynamic>> _fetch() async {
    final id = widget.profileId;
    if (id == null || id.isEmpty) return {};
    final client = HamsatSupabase.client;
    final results = await Future.wait<dynamic>([
      client
          .rpc('get_profile_stats', params: {'p_profile_id': id})
          .then((value) => value),
      client
          .from('user_progress')
          .select('xp,level')
          .eq('user_id', id)
          .maybeSingle()
          .then((value) => value),
      client
          .from('user_badges')
          .select(
            'earned_at,badge:badge_catalog(id,name,description,icon,rarity)',
          )
          .eq('user_id', id)
          .order('earned_at', ascending: false)
          .then((value) => value),
      client
          .from('user_inventory')
          .select('item_id,item:shop_items(id,name,item_type,rarity,image_url)')
          .eq('user_id', id)
          .order('purchased_at', ascending: false)
          .limit(12)
          .then((value) => value),
    ]);
    final badges = (results[2] as List)
        .map(
          (row) =>
              (row['badge'] as Map<String, dynamic>?) ?? <String, dynamic>{},
        )
        .where((row) => row['id'] != null)
        .toList();
    final items = (results[3] as List)
        .map(
          (row) =>
              (row['item'] as Map<String, dynamic>?) ?? <String, dynamic>{},
        )
        .where((row) => row['id'] != null)
        .toList();
    return {
      'stats': results[0] as Map<String, dynamic>? ?? {},
      'progress': results[1] as Map<String, dynamic>? ?? {'xp': 0, 'level': 1},
      'badges': badges,
      'items': items,
    };
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
    future: _load,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          color: HamsatApp.surface,
          child: Padding(
            padding: EdgeInsets.all(16),
            child: LinearProgressIndicator(color: HamsatApp.gold),
          ),
        );
      }
      if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
        return const SizedBox.shrink();
      }
      final data = snapshot.data!;
      final stats = data['stats'] as Map<String, dynamic>;
      final progress = data['progress'] as Map<String, dynamic>;
      final badges = (data['badges'] as List).cast<Map<String, dynamic>>();
      final items = (data['items'] as List).cast<Map<String, dynamic>>();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: HamsatApp.surface,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
              child: Row(
                children: [
                  _SocialMetric(label: 'يتابع', value: stats['following'] ?? 0),
                  _SocialMetric(
                    label: 'المتابعون',
                    value: stats['followers'] ?? 0,
                  ),
                  _SocialMetric(
                    label: 'الأصدقاء',
                    value: stats['friends'] ?? 0,
                  ),
                  _SocialMetric(label: 'الزوار', value: stats['visitors'] ?? 0),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            color: HamsatApp.surface,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.stars_rounded,
                        color: HamsatApp.gold,
                        size: 23,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'مستوى العضوية',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Text(
                        'LV.' + (progress['level'] ?? 1).toString(),
                        style: const TextStyle(
                          color: HamsatApp.gold,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (progress['xp'] ?? 0).toString() + ' XP',
                    style: const TextStyle(color: Colors.white60, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  if (badges.isNotEmpty) ...[
                    const Text(
                      'الشارات والإنجازات',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: badges
                          .take(8)
                          .map(
                            (badge) => Chip(
                              avatar: Text(badge['icon']?.toString() ?? '✦'),
                              label: Text(badge['name']?.toString() ?? 'شارة'),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  if (items.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const Text(
                      'أحدث المقتنيات',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 82,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: items
                            .map(
                              (item) => Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 10,
                                ),
                                child: SizedBox(
                                  width: 76,
                                  child: Column(
                                    children: [
                                      CircleAvatar(
                                        radius: 24,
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
                                            ? const Icon(Icons.auto_awesome)
                                            : null,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item['name']?.toString() ?? 'عنصر',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 10),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _SocialMetric extends StatelessWidget {
  const _SocialMetric({required this.label, required this.value});
  final String label;
  final dynamic value;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      children: [
        Text(
          value.toString(),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: HamsatApp.gold,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.white60),
        ),
      ],
    ),
  );
}

class _StaffToolsShortcut extends StatefulWidget {
  const _StaffToolsShortcut();
  @override
  State<_StaffToolsShortcut> createState() => _StaffToolsShortcutState();
}

class _StaffToolsShortcutState extends State<_StaffToolsShortcut> {
  late Future<bool> _available;

  @override
  void initState() {
    super.initState();
    _available = _check();
  }

  Future<bool> _check() async {
    final id = HamsatSupabase.client.auth.currentUser?.id;
    if (id == null) return false;
    try {
      final row = await HamsatSupabase.client
          .from('staff_roles')
          .select('active,permissions')
          .eq('user_id', id)
          .maybeSingle();
      final permissions = row?['permissions'];
      return row?['active'] == true &&
          permissions is List &&
          permissions.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: _available,
    builder: (context, snapshot) {
      if (snapshot.data != true) return const SizedBox.shrink();
      return OutlinedButton.icon(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const StaffToolsScreen()),
        ),
        icon: const Icon(
          Icons.admin_panel_settings_outlined,
          color: HamsatApp.gold,
        ),
        label: const Text('أدوات المشرف'),
        style: OutlinedButton.styleFrom(
          foregroundColor: HamsatApp.gold,
          side: BorderSide(color: HamsatApp.gold.withValues(alpha: .35)),
        ),
      );
    },
  );
}

class _EquippedCosmetics extends StatefulWidget {
  const _EquippedCosmetics({required this.profile});
  final Map<String, dynamic> profile;

  @override
  State<_EquippedCosmetics> createState() => _EquippedCosmeticsState();
}

class _EquippedCosmeticsState extends State<_EquippedCosmetics> {
  late Future<List<Map<String, dynamic>>> _items;

  static const _slots = <String, String>{
    'equipped_profile_frame_id': 'إطار الصورة',
    'equipped_frame_id': 'الإطار',
    'equipped_entrance_id': 'دخولية',
    'equipped_emoji_pack_id': 'حزمة إيموجي',
    'equipped_bubble_id': 'فقاعة',
    'equipped_special_id': 'مظهر خاص',
    'equipped_sound_frame_id': 'إطار صوتي',
    'equipped_voice_wave_id': 'موجة صوتية',
  };

  @override
  void initState() {
    super.initState();
    _items = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final ids = <String, String>{};
    for (final entry in _slots.entries) {
      final value = widget.profile[entry.key]?.toString();
      if (value != null && value.isNotEmpty) ids[value] = entry.value;
    }
    if (ids.isEmpty) return [];
    final rows = await HamsatSupabase.client
        .from('shop_items')
        .select('id,name,item_type,image_url,animation_url,rarity')
        .inFilter('id', ids.keys.toList());
    return (rows as List)
        .cast<Map<String, dynamic>>()
        .map(
          (item) => {
            ...item,
            'slot_label':
                ids[item['id'].toString()] ??
                item['item_type']?.toString() ??
                'عنصر',
          },
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<List<Map<String, dynamic>>>(
        future: _items,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Card(
              color: HamsatApp.surface,
              child: Padding(
                padding: EdgeInsets.all(14),
                child: LinearProgressIndicator(color: HamsatApp.gold),
              ),
            );
          }
          final items = snapshot.data ?? const <Map<String, dynamic>>[];
          return Card(
            color: HamsatApp.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
              side: BorderSide(color: HamsatApp.gold.withValues(alpha: .18)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.checkroom_outlined, color: HamsatApp.gold),
                      SizedBox(width: 8),
                      Text(
                        'العناصر المجهزة',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (items.isEmpty)
                    const Text(
                      'لا توجد إطارات أو دخوليات مجهزة حاليًا.',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    )
                  else
                    Wrap(
                      spacing: 9,
                      runSpacing: 9,
                      children: items.map((item) {
                        final image = item['image_url']?.toString() ?? '';
                        final animation =
                            item['animation_url']?.toString() ?? '';
                        final isEntrance =
                            item['item_type']?.toString() == 'entrance';
                        return SizedBox(
                          width: 132,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (isEntrance && animation.isNotEmpty)
                                _CosmeticAnimationPreview(url: animation)
                              else
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: image.isEmpty
                                      ? Container(
                                          height: 76,
                                          color: Colors.black26,
                                          child: const Center(
                                            child: Icon(
                                              Icons.auto_awesome,
                                              color: HamsatApp.gold,
                                            ),
                                          ),
                                        )
                                      : Image.network(
                                          image,
                                          height: 76,
                                          width: 132,
                                          fit: BoxFit.contain,
                                          errorBuilder: (_, __, ___) =>
                                              const SizedBox(
                                                height: 76,
                                                child: Center(
                                                  child: Icon(
                                                    Icons.broken_image_outlined,
                                                  ),
                                                ),
                                              ),
                                        ),
                                ),
                              const SizedBox(height: 5),
                              Text(
                                item['name']?.toString() ?? 'عنصر',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                item['slot_label']?.toString() ?? '',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: HamsatApp.teal,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
              ),
            ),
          );
        },
      );
}

class _CosmeticAnimationPreview extends StatefulWidget {
  const _CosmeticAnimationPreview({required this.url});
  final String url;

  @override
  State<_CosmeticAnimationPreview> createState() =>
      _CosmeticAnimationPreviewState();
}

class _CosmeticAnimationPreviewState extends State<_CosmeticAnimationPreview> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
      );
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_failed || controller == null) {
      return Container(
        height: 76,
        width: 132,
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(11),
        ),
        child: const Center(
          child: Icon(Icons.movie_outlined, color: HamsatApp.gold),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(11),
      child: SizedBox(
        height: 76,
        width: 132,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      ),
    );
  }
}
