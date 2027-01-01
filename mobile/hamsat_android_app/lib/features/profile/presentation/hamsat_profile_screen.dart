import 'dart:math' as math;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../wallet/presentation/hamsat_wallet_screen.dart';
import '../../shop/presentation/hamsat_shop_screen.dart';
import '../../agency/presentation/hamsat_agency_screen.dart';
import '../../admin/presentation/hamsat_admin_screen.dart';
import '../../friends/presentation/hamsat_friends_screen.dart';
import '../../search/presentation/hamsat_search_screen.dart';
import '../../family/presentation/hamsat_family_screen.dart';
import '../../bookmarks/presentation/hamsat_bookmarks_screen.dart';
import '../../settings/presentation/hamsat_settings_screen.dart';
import '../../levels/presentation/hamsat_levels_screen.dart';
import '../../cp/presentation/hamsat_cp_screen.dart';
import '../../recent_rooms/presentation/hamsat_recent_rooms_screen.dart';
import '../../charisma/presentation/hamsat_charisma_ranking_screen.dart';
import '../../tasks/presentation/hamsat_tasks_screen.dart';
import '../../inventory/presentation/hamsat_inventory_screen.dart';
import '../../notifications/presentation/hamsat_notifications_screen.dart';
import 'hamsat_profile_extra_screens.dart';
import 'hamsat_membership_screen.dart';

class HamsatProfileScreen extends StatefulWidget {
  const HamsatProfileScreen({super.key, this.session});

  final Session? session;

  @override
  State<HamsatProfileScreen> createState() => _HamsatProfileScreenState();
}

class _HamsatProfileScreenState extends State<HamsatProfileScreen> {
  late Future<_ProfileData> _profile;
  bool _claimingDaily = false;

  @override
  void initState() {
    super.initState();
    _profile = _loadProfile();
  }

  Future<_ProfileData> _loadProfile() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
    final profile = await client.from('profiles').select(
      'id,public_id,handle,display_name,bio,country,age,vip_level,wealth_level,charisma_level,avatar_url,cover_url,equipped_profile_frame_id',
    ).eq('id', user.id).maybeSingle();
    if (profile == null) throw Exception('لم يتم العثور على ملف الحساب.');
    final equippedFrameId = profile['equipped_profile_frame_id']?.toString();
    final frameItem = equippedFrameId == null || equippedFrameId.isEmpty
        ? null
        : await client.from('shop_items')
            .select('image_url')
            .eq('id', equippedFrameId)
            .eq('item_type', 'profile_frame')
            .maybeSingle();
    final wallet = await client.from('wallets').select('balance,daily_claimed_at')
        .eq('user_id', user.id).maybeSingle();
    Map<String, dynamic> stats = {};
    try {
      final rawStats = await client.rpc('get_profile_stats', params: {'p_profile_id': user.id});
      if (rawStats is Map) stats = Map<String, dynamic>.from(rawStats);
    } catch (_) {
      // Keep the profile usable if the optional social counters are unavailable.
    }
    var isAdmin = false;
    try {
      isAdmin = await client.rpc('is_admin') == true;
    } catch (_) {
      // Admin visibility is optional; a permission/RPC hiccup must not hide
      // the member's own profile or wallet.
    }
    return _ProfileData(
      displayName: (profile['display_name'] ?? 'عضو همسات').toString(),
      handle: (profile['handle'] ?? '').toString(),
      publicId: (profile['public_id'] ?? '').toString(),
      bio: (profile['bio'] ?? '').toString(),
      country: (profile['country'] ?? '').toString(),
      age: (profile['age'] as num?)?.toInt(),
      avatarUrl: profile['avatar_url']?.toString(),
      coverUrl: profile['cover_url']?.toString(),
      profileFrameUrl: frameItem?['image_url']?.toString(),
      vip: (profile['vip_level'] as num?)?.toInt() ?? 0,
      wealth: (profile['wealth_level'] as num?)?.toInt() ?? 1,
      charisma: (profile['charisma_level'] as num?)?.toInt() ?? 1,
      balance: (wallet?['balance'] as num?)?.toInt() ?? 0,
      dailyClaimedAt: DateTime.tryParse(wallet?['daily_claimed_at']?.toString() ?? '')?.toUtc(),
      followers: (stats['followers'] as num?)?.toInt() ?? 0,
      following: (stats['following'] as num?)?.toInt() ?? 0,
      isAdmin: isAdmin,
    );
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final next = _loadProfile();
    setState(() => _profile = next);
    await next;
  }

  Future<void> _claimDailyReward() async {
    if (_claimingDaily) return;
    setState(() => _claimingDaily = true);
    try {
      final balance = await HamsatSupabase.client.rpc('claim_daily_reward');
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم استلام المكافأة اليومية. رصيدك الآن: $balance')),
        );
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    } finally {
      if (mounted) setState(() => _claimingDaily = false);
    }
  }

  Future<void> _pickAvatar() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1200,
      );
      if (image == null) return;
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('انتهت جلسة الدخول.');
      final path = '${user.id}/profile/avatar_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await HamsatSupabase.client.storage.from('hamsat-media').upload(
        path,
        File(image.path),
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      final url = HamsatSupabase.client.storage.from('hamsat-media').getPublicUrl(path);
      await HamsatSupabase.client.from('profiles').update({'avatar_url': url}).eq('id', user.id);
      await _refresh();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث الصورة: $error')));
    }
  }

  Future<void> _pickCover() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 82,
        maxWidth: 1600,
      );
      if (image == null) return;
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('انتهت جلسة الدخول.');
      final path = '${user.id}/profile/cover_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await HamsatSupabase.client.storage.from('hamsat-media').upload(
        path,
        File(image.path),
        fileOptions: const FileOptions(contentType: 'image/jpeg'),
      );
      final url = HamsatSupabase.client.storage.from('hamsat-media').getPublicUrl(path);
      await HamsatSupabase.client.from('profiles').update({'cover_url': url}).eq('id', user.id);
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث صورة الغلاف.')),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تحديث صورة الغلاف: $error')),
      );
    }
  }

  Future<void> _editProfile(_ProfileData profile) async {
    final name = TextEditingController(text: profile.displayName);
    final bio = TextEditingController(text: profile.bio);
    final country = TextEditingController(text: profile.country);
    final values = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surface,
        title: const Text('تعديل الملف الشخصي', style: TextStyle(color: HamsatColors.gold)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, maxLength: 40, textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'الاسم الظاهر')),
          TextField(controller: bio, maxLength: 240, maxLines: 3, textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'نبذة عنك')),
          TextField(controller: country, maxLength: 60, textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(labelText: 'البلد')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, [
            name.text.trim(), bio.text.trim(), country.text.trim(),
          ]), child: const Text('حفظ')),
        ],
      ),
    );
    name.dispose();
    bio.dispose();
    country.dispose();
    if (values == null) return;
    if (values[0].isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الاسم الظاهر مطلوب.')));
      return;
    }
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('انتهت جلسة الدخول.');
      await HamsatSupabase.client.from('profiles').update({
        'display_name': values[0],
        'bio': values[1],
        'country': values[2],
      }).eq('id', user.id);
      await _refresh();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث الملف الشخصي.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر حفظ التعديلات: $error')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
      title: const Text('خاصتي'),
      actions: [
        IconButton(
          tooltip: 'تحديث الملف',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: 'تعديل الملف الشخصي',
          onPressed: () async {
            final data = await _profile;
            if (mounted) await _editProfile(data);
          },
          icon: const Icon(Icons.edit_outlined),
        ),
      ],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<_ProfileData>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 120),
              Center(child: Text('تعذر تحميل الملف الشخصي\n${snapshot.error}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
            ]);
          }
          final p = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 124),
            children: [
              _profileHeader(p),
              const SizedBox(height: 12),
              _walletCard(p.balance),
              const SizedBox(height: 12),
              _spinBanner(),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: HamsatColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      textDirection: TextDirection.rtl,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('HAMSAT SERVICES', style: TextStyle(
                                color: Color(0xFFE2B84B), fontSize: 8,
                                letterSpacing: 1.2, fontWeight: FontWeight.w900)),
                              SizedBox(height: 3),
                              Text('الخدمات والأدوات', style: TextStyle(
                                color: Color(0xFFFFFFFF), fontWeight: FontWeight.w900, fontSize: 16)),
                            ],
                          ),
                        ),
                        Container(
                          width: 27, height: 27, alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF100802),
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: HamsatColors.gold.withValues(alpha: .35)),
                          ),
                          child: const Text('08', style: TextStyle(
                            color: HamsatColors.gold, fontSize: 10, fontWeight: FontWeight.w900)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 10,
                      childAspectRatio: MediaQuery.sizeOf(context).width <= 360 ? .78 : .88,
                      children: [
                        _serviceTile(HamsatSvgIcon(name: 'coins', size: 39), 'المحفظة والسجل', 'إدارة الرصيد والشحن', '/wallet', customIcon: 'coins'),
                        _serviceTile(HamsatSvgIcon(name: 'shop', size: 39), 'متجر العناصر', 'الإطارات والدخوليات المميزة', '/shop', customIcon: 'shop'),
                        _serviceTile(HamsatSvgIcon(name: 'bag', size: 39), 'الحقيبة', 'مقتنياتك الخاصة', '/inventory', customIcon: 'bag'),
                        _serviceTile(HamsatSvgIcon(name: 'users', size: 39), 'العائلة', 'إنشاء عائلة أو الانضمام بكود', '/family', customIcon: 'users'),
                        _serviceTile(HamsatSvgIcon(name: 'users', size: 39), 'دعوة مستخدم', 'دعوة الأصدقاء إلى همسات', '/invite', customIcon: 'users'),
                        _serviceTile(HamsatSvgIcon(name: 'settings', size: 39), 'الإعدادات', 'اللغة والخصوصية والحساب', '/settings', customIcon: 'settings'),
                        _serviceTile(HamsatSvgIcon(name: 'tasks', size: 39), 'مركز المهام', 'المهام والمكافآت', '/tasks', customIcon: 'tasks'),
                        _serviceTile(HamsatSvgIcon(name: 'vip', size: 39), 'VIP والنبلاء', 'مزايا العضويات الملكية', '/aristocracy', customIcon: 'vip'),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _savedMomentsShortcut(),
              const SizedBox(height: 12),
              _serviceDirectory(p),

            ],
          );
        },
      ),
    ),
  );

  Widget _savedMomentsShortcut() => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const HamsatBookmarksScreen(),
    )),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF24180F), Color(0xFF170D05)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .32)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 10,
            offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Container(
            width: 43,
            height: 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF170D05),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .3)),
            ),
            child: HamsatSvgIcon(name: 'moments', size: 26),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('اللحظات المحفوظة',
                  style: TextStyle(color: Color(0xFFF0D7A5),
                    fontSize: 14, fontWeight: FontWeight.w900)),
                SizedBox(height: 3),
                Text('المنشورات التي احتفظتِ بها للعودة إليها',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFFC8B695), fontSize: 9)),
              ],
            ),
          ),
          HamsatSvgIcon(name: 'moments', size: 20),
        ],
      ),
    ),
  );

  Widget _profileHeader(_ProfileData p) {
    final claimedAt = p.dailyClaimedAt;
    final dailyReady = claimedAt == null || DateTime.now().toUtc().isAfter(claimedAt.add(const Duration(hours: 24)));
    return Container(
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .22),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Column(children: [
      Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 180,
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF3B2817), Color(0xFF24180F), Color(0xFF100802)],
              ),
              image: p.coverUrl != null && p.coverUrl!.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(p.coverUrl!),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                        Colors.black.withValues(alpha: .24),
                        BlendMode.darken,
                      ),
                    )
                  : null,
            ),
          ),
          Positioned(
            bottom: 9,
            left: 9,
            child: TextButton.icon(
              onPressed: _pickCover,
              icon: const Icon(Icons.panorama_outlined, size: 16),
              label: const Text('تغيير الغلاف'),
              style: TextButton.styleFrom(
                foregroundColor: Colors.white,
                backgroundColor: Colors.black.withValues(alpha: .42),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 12,
            child: const Text('H A M S A T  ✦',
              style: TextStyle(color: Color(0xFFFFE8B0),
                fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 2)),
          ),
          Positioned(
            top: 8,
            right: 9,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p.isAdmin)
                  IconButton(
                    tooltip: 'لوحة الإدارة',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const HamsatAdminScreen())),
                    icon: const Icon(Icons.shield_rounded, color: HamsatColors.gold, size: 18),
                  ),
                TextButton.icon(
                  onPressed: _claimingDaily || !dailyReady ? null : _claimDailyReward,
                  icon: _claimingDaily
                      ? const SizedBox(width: 13, height: 13,
                          child: CircularProgressIndicator(strokeWidth: 2, color: HamsatColors.gold))
                      : const Icon(Icons.calendar_month_rounded, size: 14),
                  label: Text(dailyReady ? 'الحضور اليومي' : 'تم الحضور',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
                  style: TextButton.styleFrom(
                    foregroundColor: HamsatColors.gold,
                    backgroundColor: Colors.black.withValues(alpha: .42),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: -43,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: HamsatColors.background,
                    border: Border.all(color: HamsatColors.gold, width: 1.6),
                    boxShadow: [
                      BoxShadow(
                        color: HamsatColors.gold.withValues(alpha: .22),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 42,
                    backgroundColor: const Color(0xFF3B2817),
                    backgroundImage: p.avatarUrl != null && p.avatarUrl!.isNotEmpty
                        ? NetworkImage(p.avatarUrl!)
                        : null,
                    child: p.avatarUrl == null || p.avatarUrl!.isEmpty
                        ? HamsatSvgIcon(name: 'profile', size: 42)
                        : null,
                  ),
                ),
                if (p.profileFrameUrl != null && p.profileFrameUrl!.isNotEmpty)
                  _ProfileFrameEffect(imageUrl: p.profileFrameUrl!),
                Positioned(
                  bottom: 1,
                  right: 1,
                  child: Material(
                    color: HamsatColors.gold,
                    shape: const CircleBorder(),
                    elevation: 3,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _pickAvatar,
                      child: const Padding(
                        padding: EdgeInsets.all(7),
                        child: Icon(Icons.camera_alt_rounded,
                          size: 15, color: Color(0xFF21170D)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 51),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 17),
        child: Column(children: [
          Text(p.displayName, textAlign: TextAlign.center, style: const TextStyle(
            color: Color(0xFFFFFFFF), fontWeight: FontWeight.w800, fontSize: 20,
          )),
          if (p.handle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text('@${p.handle}', textDirection: TextDirection.ltr,
              style: const TextStyle(color: HamsatColors.gold, fontSize: 12)),
          ],
          const SizedBox(height: 10),
          if (p.publicId.isNotEmpty) ...[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: HamsatColors.gold.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: HamsatColors.gold.withValues(alpha: .34)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('ID: ${p.publicId}',
                    style: const TextStyle(color: Color(0xFFE8D49B), fontSize: 11)),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'نسخ ID',
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                    onPressed: () => Clipboard.setData(
                      ClipboardData(text: p.publicId),
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 15, color: HamsatColors.gold),
                  ),
                ],
              ),
            ),
          ],
          if (p.bio.isNotEmpty) ...[
            const SizedBox(height: 11),
            Text(p.bio, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFDCEBFF), height: 1.6)),
          ],
          if (p.country.isNotEmpty || p.age != null) ...[
            const SizedBox(height: 9),
            Text([
              if (p.country.isNotEmpty) p.country,
              if (p.age != null) p.age.toString() + ' سنة',
            ].join(' • '), style: const TextStyle(color: Color(0xFFA8987E), fontSize: 11)),
          ],
          const SizedBox(height: 5),
          TextButton.icon(
            onPressed: _pickAvatar,
            icon: HamsatSvgIcon(name: 'frame', size: 16),
            label: const Text('تغيير الصورة الشخصية'),
            style: TextButton.styleFrom(foregroundColor: HamsatColors.gold),
          ),
          const SizedBox(height: 10),
          _levelsCard(p),
          const SizedBox(height: 10),
          _membershipStrip(),
          const SizedBox(height: 9),
          _profileStatsRow(p),
        ]),
      ),
    ]),
  );
  }

  Widget _profileStatsRow(_ProfileData p) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 9),
    decoration: BoxDecoration(
      color: const Color(0xFF170D05),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: Row(
      children: [
        _profileStatCell(p.following, 'المتابعة', '/friends'),
        Container(width: 1, height: 31, color: HamsatColors.gold.withValues(alpha: .22)),
        _profileStatCell(p.followers, 'المعجبون', '/friends'),
        Container(width: 1, height: 31, color: HamsatColors.gold.withValues(alpha: .22)),
        _profileStatCell(p.charisma, 'الكاريزما', '/charisma'),
      ],
    ),
  );

  Widget _profileStatCell(int value, String label, String route) => Expanded(
    child: InkWell(
      onTap: () => _openServiceRoute(route),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value.toString(), style: const TextStyle(
            color: Color(0xFFFFE5AE), fontSize: 14, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Color(0xFFB9A98D), fontSize: 9)),
        ],
      ),
    ),
  );

  Widget _spinBanner() => InkWell(
    borderRadius: BorderRadius.circular(17),
    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('عجلة الحظ ونظام الماس والسحب غير مفعّلة حالياً.')),
    ),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF24180F), Color(0xFF100802)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Container(
            width: 48, height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const SweepGradient(colors: [
                Color(0xFFD9BD83), Color(0xFF1768D2), Color(0xFFF0D7A5), Color(0xFFD9BD83),
              ]),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .28), blurRadius: 9)],
            ),
            child: Container(
              width: 39, height: 39,
              decoration: const BoxDecoration(
                color: Color(0xFF170D05), shape: BoxShape.circle,
              ),
              child: const Icon(Icons.casino_rounded, color: HamsatColors.gold, size: 24),
            ),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('LUCKY SPIN · DIAMONDS', style: TextStyle(
                  color: Color(0xFFE2B84B), fontSize: 8, letterSpacing: 1,
                  fontWeight: FontWeight.w900)),
                SizedBox(height: 3),
                Text('عجلة الحظ والسحب', style: TextStyle(
                  color: Color(0xFFF0D7A5), fontSize: 13, fontWeight: FontWeight.w900)),
                SizedBox(height: 3),
                Text('الماس غير مفعّل حالياً · السحب غير متاح',
                  maxLines: 2, style: TextStyle(color: Colors.white54, fontSize: 9)),
              ],
            ),
          ),
          const SizedBox(width: 7),
          Container(
            width: 35, height: 35, alignment: Alignment.center,
            decoration: BoxDecoration(
              color: HamsatColors.gold,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Text('GO', style: TextStyle(
              color: Color(0xFF21170D), fontWeight: FontWeight.w900, fontSize: 10)),
          ),
        ],
      ),
    ),
  );

  Widget _walletCard(int balance) => Row(
    children: [
      Expanded(
        child: _currencyCard(
          iconName: 'coins',
          title: 'COINS',
          value: balance.toString(),
          caption: 'الرصيد المتاح',
          enabled: true,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _currencyCard(
          iconName: 'diamond',
          title: 'DIAMONDS',
          value: 'غير مفعّل',
          caption: 'بانتظار اعتماد نظام الماس',
          enabled: false,
        ),
      ),
    ],
  );

  Widget _currencyCard({
    required String iconName,
    required String title,
    required String value,
    required String caption,
    required bool enabled,
  }) => Container(
    constraints: const BoxConstraints(minHeight: 86),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF24180F), Color(0xFF100802)],
      ),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(
        color: HamsatColors.gold.withValues(alpha: enabled ? .32 : .18),
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .22),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Row(
      textDirection: TextDirection.rtl,
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF170D05),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .27)),
          ),
          child: HamsatSvgIcon(name: iconName, size: 36),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFC8AA70),
                  fontSize: 8,
                  letterSpacing: .5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: enabled ? const Color(0xFFFFF0CE) : Colors.white54,
                  fontSize: enabled ? 14 : 11,
                  height: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                caption,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFA99D88),
                  fontSize: 9,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        HamsatSvgIcon(name: 'home', size: 15),
      ],
    ),
  );

  Widget _membershipStrip() => Row(
    children: [
      Expanded(
        child: _membershipTile(
          title: 'عضوية VIP',
          subtitle: 'اكتشفي مزايا VIP',
          icon: HamsatSvgIcon(name: 'vip', size: 39),
          colors: const [Color(0xFF176044), Color(0xFF0C2D22)],
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _membershipTile(
          title: 'النبيل',
          subtitle: 'المزايا والشارات الملكية',
          icon: HamsatSvgIcon(name: 'trophy', size: 39),
          colors: const [Color(0xFF6E1D20), Color(0xFF2C0E10)],
        ),
      ),
    ],
  );

  Widget _membershipTile({
    required String title,
    required String subtitle,
    required Widget icon,
    required List<Color> colors,
  }) => InkWell(
    borderRadius: BorderRadius.circular(16),
    onTap: () => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => const HamsatMembershipScreen(),
    )),
    child: Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .52)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 9,
            offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: .28),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .35)),
            ),
            child: icon,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('HAMSAT MEMBERSHIP',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Color(0xFFE6C987), fontSize: 7,
                    fontWeight: FontWeight.w900, letterSpacing: .35)),
                const SizedBox(height: 3),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFFFF0C9),
                    fontSize: 13, fontWeight: FontWeight.w900)),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFE1CFA8), fontSize: 8)),
              ],
            ),
          ),
          HamsatSvgIcon(name: 'home', size: 16),
        ],
      ),
    ),
  );

  Widget _levelsCard(_ProfileData p) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .16)),
    ),
    child: Row(children: [
      _level('الكاريزما', p.charisma, 'mic'),
      _level('الثروة', p.wealth, 'diamond'),
      _level('VIP', p.vip, 'vip'),
    ]),
  );

  Widget _level(String label, int value, String iconName) => Expanded(
    child: Column(
      children: [
        Container(
          width: 58,
          height: 58,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              colors: [Color(0xFF3B2817), Color(0xFF21170D)],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .38)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .24),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: HamsatSvgIcon(name: iconName, size: 43),
        ),
        const SizedBox(height: 7),
        Text(
          value.toString(),
          style: const TextStyle(
            color: HamsatColors.gold,
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white60, fontSize: 11),
        ),
      ],
    ),
  );

  void _openServiceRoute(String route) {
    if (route == '/logout') {
      showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: HamsatColors.surface,
          title: const Text('تسجيل الخروج', style: TextStyle(color: HamsatColors.gold)),
          content: const Text('هل تريدين تسجيل الخروج من همسات؟',
            style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء')),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('تسجيل الخروج'),
            ),
          ],
        ),
      ).then((confirmed) async {
        if (confirmed == true) {
          await HamsatSupabase.client.auth.signOut();
          if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
        }
      });
      return;
    }
    final pages = <String, Widget Function()>{
      '/notifications': () => const HamsatNotificationsScreen(),
      '/family': () => const HamsatFamilyScreen(),
      '/friends': () => const HamsatFriendsScreen(),
      '/search': () => const HamsatSearchScreen(),
      '/invite': () => const HamsatInviteScreen(),
      '/bookmarks': () => const HamsatBookmarksScreen(),
      '/wallet': () => const HamsatWalletScreen(),
      '/shop': () => const HamsatShopScreen(),
      '/agency': () => const HamsatAgencyScreen(),
      '/admin': () => const HamsatAdminScreen(),
      '/inventory': () => const HamsatInventoryScreen(),
      '/tasks': () => const HamsatTasksScreen(),
      '/charisma': () => const HamsatCharismaRankingScreen(),
      '/recent-rooms': () => const HamsatRecentRoomsScreen(),
      '/cp': () => const HamsatCpScreen(),
      '/levels': () => const HamsatLevelsScreen(),
      '/settings': () => const HamsatSettingsScreen(),
      '/aristocracy': () => const HamsatMembershipScreen(),
    };
    final factory = pages[route];
    if (factory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('هذه الخدمة لم تُنقل إلى Flutter بعد.')),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => factory()));
  }

  Widget _serviceRow(IconData icon, String title, String subtitle, String route,
      {String? customIcon}) => InkWell(
    onTap: () => _openServiceRoute(route),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          Container(
            width: 36, height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF24180F),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .32)),
            ),
            child: customIcon == null
                ? Icon(icon, color: HamsatColors.gold, size: 20)
                : HamsatSvgIcon(name: customIcon, size: 27),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(
                  color: Color(0xFFE8D4A8), fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, style: const TextStyle(
                  color: Color(0xFFA99D88), fontSize: 9)),
              ],
            ),
          ),
          const SizedBox(width: 18),
        ],
      ),
    ),
  );

  Widget _serviceDirectory(_ProfileData p) {
    final entries = <(IconData, String, String, String, String?)>[
      (Icons.people_alt_outlined, 'الوكالات', 'الانتسابات وسجل الشحن', '/agency', 'agency'),
      (Icons.person_add_alt_1_rounded, 'دعوة مستخدم', 'دعوة الأصدقاء إلى همسات', '/invite', 'users'),
      (Icons.workspace_premium_rounded, 'VIP والنبـلاء', 'مزايا العضويات والشارات الملكية', '/aristocracy', 'vip'),
      (Icons.emoji_events_rounded, 'ترتيب الكاريزما', 'قائمة الأعضاء حسب مستوى الكاريزما', '/charisma', 'trophy'),
      (Icons.family_restroom_rounded, 'العائلة', 'إنشاء عائلة أو الانضمام بكود', '/family', 'users'),
      (Icons.people_alt_outlined, 'الأصدقاء', 'قائمة الأصدقاء وطلبات الصداقة', '/friends', 'users'),
      (Icons.search_rounded, 'البحث عن الأعضاء', 'ابحثي بالاسم أو المعرّف', '/search', 'profile'),
      (Icons.notifications_none_rounded, 'الإشعارات', 'التنبيهات والأنشطة الواردة', '/notifications', 'calendar'),
      (Icons.bookmark_border_rounded, 'المحفوظات', 'اللحظات التي حفظتها', '/bookmarks', 'moments'),
      (Icons.favorite_outline_rounded, 'مساحة CP', 'المساحة المشتركة مع الأصدقاء', '/cp', 'diamond'),
      (Icons.history_rounded, 'غرفي الأخيرة', 'العودة إلى الغرف التي زرتها', '/recent-rooms', 'rooms'),
      (Icons.account_balance_wallet_outlined, 'المحفظة والسجل', 'الرصيد والحركات المالية', '/wallet', 'coins'),
      if (p.isAdmin) (Icons.admin_panel_settings_outlined, 'لوحة الإدارة', 'إدارة همسات والأعضاء', '/admin', 'castle'),
      (Icons.settings_outlined, 'الإعدادات', 'اللغة والخصوصية والحساب', '/settings', 'settings'),
    ];
    return Container(
      decoration: BoxDecoration(
        color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .2)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          iconColor: HamsatColors.gold,
          collapsedIconColor: HamsatColors.gold,
          leading: const HamsatSvgIcon(name: 'shop', size: 39),
          title: const Text('كل الخدمات', style: TextStyle(
            color: Color(0xFFFFFFFF), fontSize: 15, fontWeight: FontWeight.w900)),
          subtitle: const Text('افتحي القائمة عند الحاجة', style: TextStyle(
            color: Color(0xFFA99D88), fontSize: 10)),
          children: [
            for (var i = 0; i < entries.length; i++) ...[
              if (i > 0) Divider(height: 1, color: HamsatColors.gold.withValues(alpha: .12)),
              _serviceRow(entries[i].$1, entries[i].$2, entries[i].$3, entries[i].$4,
                customIcon: entries[i].$5),
            ],
            Divider(height: 1, color: HamsatColors.gold.withValues(alpha: .12)),
            _serviceRow(Icons.logout_rounded, 'تسجيل الخروج', 'الخروج من حساب همسات', '/logout'),
          ],
        ),
      ),
    );
  }

  Widget _serviceTile(Widget icon, String title, String subtitle, String route, {String? customIcon}) {
    final compact = MediaQuery.sizeOf(context).width <= 360;
    return Tooltip(
      message: subtitle,
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () => _openServiceRoute(route),
      child: Container(
        constraints: BoxConstraints(minHeight: compact ? 94 : 102),
        padding: const EdgeInsets.fromLTRB(5, 9, 5, 11),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF24180F), Color(0xFF170D05)],
          ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              width: compact ? 50 : 54,
              height: compact ? 50 : 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: const RadialGradient(colors: [Color(0xFFA36D25), Color(0xFF120E0A)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: HamsatColors.gold.withValues(alpha: .38)),
              ),
              child: customIcon == null ? icon : HamsatSvgIcon(name: customIcon, size: compact ? 43 : 47),
            ),
            const SizedBox(height: 7),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(color: const Color(0xFFF0D8AA), fontSize: compact ? 9 : 10, height: 1.15, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    ),
  );
  }
}

class _ProfileFrameEffect extends StatefulWidget {
  const _ProfileFrameEffect({required this.imageUrl});
  final String imageUrl;

  @override
  State<_ProfileFrameEffect> createState() => _ProfileFrameEffectState();
}

class _ProfileFrameEffectState extends State<_ProfileFrameEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final pulse = (math.sin(_controller.value * math.pi * 2) + 1) / 2;
      return SizedBox(
        width: 124,
        height: 124,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 108 + pulse * 8,
              height: 108 + pulse * 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: HamsatColors.gold.withValues(alpha: .12 + pulse * .25),
                    blurRadius: 12 + pulse * 18,
                    spreadRadius: pulse * 3,
                  ),
                ],
              ),
            ),
            Transform.rotate(
              angle: _controller.value * math.pi * 2,
              child: Container(
                width: 114,
                height: 114,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: HamsatColors.gold.withValues(alpha: .12 + pulse * .5),
                    width: 1.2,
                  ),
                ),
              ),
            ),
            child!,
          ],
        ),
      );
    },
    child: Image.network(
      widget.imageUrl,
      width: 118,
      height: 118,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    ),
  );
}

class _ProfileData {
  const _ProfileData({
    required this.displayName, required this.handle, required this.publicId,
    required this.bio, required this.country, required this.age, required this.avatarUrl,
    required this.coverUrl, required this.profileFrameUrl, required this.vip, required this.wealth,
    required this.charisma, required this.balance, required this.dailyClaimedAt,
    required this.followers, required this.following, required this.isAdmin,
  });
  final String displayName, handle, publicId, bio, country;
  final int? age;
  final String? avatarUrl, coverUrl, profileFrameUrl;
  final int vip, wealth, charisma, balance;
  final DateTime? dailyClaimedAt;
  final int followers, following;
  final bool isAdmin;
}