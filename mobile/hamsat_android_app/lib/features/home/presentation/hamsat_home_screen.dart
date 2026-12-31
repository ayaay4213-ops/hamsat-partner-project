import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';
import '../../recent_rooms/data/recent_rooms_service.dart';
import '../../moments/presentation/hamsat_moments_screen.dart';
import '../../messages/presentation/hamsat_inbox_screen.dart';
import '../../profile/presentation/hamsat_profile_screen.dart';
import '../../voice/presentation/hamsat_voice_room_screen.dart';
import '../../notifications/presentation/hamsat_notifications_screen.dart';
import '../../charisma/presentation/hamsat_charisma_ranking_screen.dart';
import '../../cp/presentation/hamsat_cp_screen.dart';
import '../../family/presentation/hamsat_family_screen.dart';
import '../../tasks/presentation/hamsat_tasks_screen.dart';
import '../../search/presentation/hamsat_search_screen.dart';

class HamsatHomeScreen extends StatefulWidget {
  const HamsatHomeScreen({super.key, this.session});

  final Session? session;

  @override
  State<HamsatHomeScreen> createState() => _HamsatHomeScreenState();
}

class _HamsatHomeScreenState extends State<HamsatHomeScreen> {
  late Future<List<_Room>> _roomsFuture;
  final _search = TextEditingController();
  String _topic = 'الكل';
  String _country = 'all';
  String _roomSort = 'popular';
  int _selectedTab = 0;
  bool _hasOwnedRoom = false;

  static const _topics = ['الكل', 'عام', 'دردشة', 'شعر وأدب', 'موسيقى', 'تقنية', 'رياضة', 'تعارف', 'ألعاب'];

  @override
  void initState() {
    super.initState();
    _roomsFuture = _loadRooms();
    _refreshOwnedRoomState();
    _search.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<_Room>> _loadRooms() async {
    final client = HamsatSupabase.client;
    final rows = <Map<String, dynamic>>[];
    const pageSize = 500;
    for (var offset = 0;; offset += pageSize) {
      final page = await client
          .from('rooms')
          .select('id,owner_id,public_id,title,topic,description,cover_url,room_emoji,seat_limit,created_at')
          .order('created_at', ascending: false)
          .range(offset, offset + pageSize - 1);
      final batch = List<Map<String, dynamic>>.from(page);
      rows.addAll(batch);
      if (batch.length < pageSize) break;
    }

    final ownerIds = rows
        .map((row) => row['owner_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final ownersById = <String, Map<String, dynamic>>{};
    if (ownerIds.isNotEmpty) {
      final owners = await client
          .from('profiles')
          .select('id,display_name,handle,avatar_url,country')
          .inFilter('id', ownerIds);
      for (final owner in List<Map<String, dynamic>>.from(owners)) {
        ownersById[owner['id'].toString()] = owner;
      }
    }

    final presenceByRoom = <String, int>{};
    try {
      final presence = await client.rpc('get_public_room_presence');
      for (final item in List<Map<String, dynamic>>.from(presence)) {
        presenceByRoom[item['room_id'].toString()] =
            (item['active_count'] as num?)?.toInt() ?? 0;
      }
    } catch (_) {
      // Room discovery remains available if public presence is temporarily unavailable.
    }

    return rows.map((row) {
      final publicNumber = row['public_id']?.toString() ?? '';
      final roomId = row['id']?.toString() ?? '';
      final ownerId = row['owner_id']?.toString() ?? '';
      final owner = ownersById[ownerId] ?? const <String, dynamic>{};
      return _Room(
        id: roomId,
        ownerId: ownerId,
        publicId: 'ROOM-${publicNumber.padLeft(6, '0')}',
        title: (row['title'] ?? 'غرفة همسات').toString(),
        topic: (row['topic'] ?? 'عام').toString(),
        description: (row['description'] ?? '').toString(),
        coverUrl: row['cover_url']?.toString(),
        emoji: (row['room_emoji'] ?? '🎙️').toString(),
        seats: (row['seat_limit'] as num?)?.toInt() ?? 20,
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '')
                ?.millisecondsSinceEpoch ??
            0,
        ownerName: (owner['display_name'] ?? owner['handle'] ?? 'عضو').toString(),
        ownerAvatarUrl: owner['avatar_url']?.toString(),
        ownerCountry: (owner['country'] ?? '').toString(),
        memberCount: presenceByRoom[roomId] ?? 0,
      );
    }).toList();
  }

  // Normalize Arabic text so search works with common keyboard variants,
  // optional diacritics, and room IDs entered with or without the ROOM prefix.
  String _normalizeSearch(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي');
  }

  Future<void> _refreshOwnedRoomState() async {
    final userId = HamsatSupabase.client.auth.currentUser?.id;
    if (userId == null) {
      if (mounted) setState(() => _hasOwnedRoom = false);
      return;
    }
    try {
      final owned = await HamsatSupabase.client
          .from('rooms')
          .select('id')
          .eq('owner_id', userId)
          .limit(1)
          .timeout(const Duration(seconds: 10));
      if (mounted) setState(() => _hasOwnedRoom = owned.isNotEmpty);
    } catch (_) {
      // The server-side unique index still prevents duplicates if this read fails.
      if (mounted) setState(() => _hasOwnedRoom = false);
    }
  }

  Future<void> _refresh() async {
    final next = _loadRooms();
    setState(() => _roomsFuture = next);
    await next;
    await _refreshOwnedRoomState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: false,
      backgroundColor: HamsatColors.background,
      body: IndexedStack(
        index: _selectedTab,
        children: [
          _roomsPage(),
          HamsatMomentsScreen(session: widget.session),
          const HamsatInboxScreen(),
          HamsatProfileScreen(session: widget.session),
        ],
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }


  Widget _roomsPage() => SafeArea(
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: RefreshIndicator(
            color: HamsatColors.gold,
            backgroundColor: HamsatColors.surfaceDeep,
            onRefresh: _refresh,
            child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              SliverToBoxAdapter(child: _officialHomeHighlights()),
              SliverToBoxAdapter(child: _searchBox()),
              SliverToBoxAdapter(child: _roomSortPicker()),
              SliverToBoxAdapter(child: _countryPicker()),
              SliverToBoxAdapter(child: _topicPicker()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                  child: Row(
                    children: [
                      const Text('الغرف الصوتية', style: TextStyle(
                        color: Color(0xFFFFFFFF), fontSize: 19, fontWeight: FontWeight.w700,
                      )),
                      const Spacer(),
                      Text('اكتشف الأصدقاء والمساحات', style: TextStyle(
                        color: Colors.white.withValues(alpha: .55), fontSize: 11,
                      )),
                    ],
                  ),
                ),
              ),
              FutureBuilder<List<_Room>>(
                future: _roomsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator(color: HamsatColors.gold)),
                    );
                  }
                  if (snapshot.hasError) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _message(
                        'تعذّر تحميل الغرف',
                        'اسحبي الشاشة للأسفل للمحاولة مجدداً.',
                        icon: Icons.wifi_off_rounded,
                      ),
                    );
                  }
                  final query = _normalizeSearch(_search.text);
                  final rooms = (snapshot.data ?? []).where((room) {
                    final topicMatches = _topic == 'الكل' || room.topic == _topic;
                    final countryMatches = _country == 'all' ||
                        _normalizeSearch(room.ownerCountry) == _normalizeSearch(_country);
                    final textMatches = query.isEmpty ||
                        _normalizeSearch(room.title).contains(query) ||
                        _normalizeSearch(room.topic).contains(query) ||
                        _normalizeSearch(room.publicId).contains(query) ||
                        _normalizeSearch(room.publicId.replaceAll(RegExp(r'[^0-9]'), '')).contains(query) ||
                        _normalizeSearch(room.ownerName).contains(query);
                    return topicMatches && countryMatches && textMatches;
                  }).toList()
                    ..sort((a, b) => _roomSort == 'new'
                        ? b.createdAt.compareTo(a.createdAt)
                        : b.memberCount.compareTo(a.memberCount));
                  if (rooms.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _message('لا توجد غرف مطابقة', 'جرّبي تصنيفاً آخر أو كلمة بحث مختلفة.',
                          icon: Icons.meeting_room_outlined),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 84),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: MediaQuery.of(context).size.width >= 620 ? 3 : 2,
                        // Match the original HAMSAT room-card proportion (1:1.08).
                        childAspectRatio: 1 / 1.08,
                        crossAxisSpacing: 9,
                        mainAxisSpacing: 9,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _roomCard(
                          rooms[index],
                          rank: _roomSort == 'popular' && index < 3 ? index + 1 : 0,
                        ),
                        childCount: rooms.length,
                      ),
                    ),
                  );
                },
              ),
            ],
            ),
          ),
        ),
      );

  Future<void> _createRoom() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) {
      _showNotice('يرجى تسجيل الدخول أولاً.');
      return;
    }
    try {
      final owned = await client.from('rooms').select('id').eq('owner_id', user.id).limit(1);
      if (owned.isNotEmpty) {
        _showNotice('يمكن لكل عضو إنشاء غرفة واحدة فقط. يمكنك إدارة غرفتك الحالية.');
        return;
      }
    } catch (error) {
      _showNotice('تعذّر التحقق من غرفتك الآن: $error');
      return;
    }

    final title = TextEditingController();
    final description = TextEditingController();
    String topic = 'دردشة';
    XFile? cover;
    bool busy = false;
    String? errorText;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              const Text('غرفة جديدة', textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              TextField(controller: title, maxLength: 50, textDirection: TextDirection.rtl,
                style: const TextStyle(color: Colors.white), decoration: _roomInputDecoration('عنوان الغرفة')),
              DropdownButtonFormField<String>(
                value: topic, dropdownColor: HamsatColors.surfaceDeep,
                style: const TextStyle(color: Color(0xFFFFFFFF)),
                decoration: _roomInputDecoration('الموضوع'),
                items: _topics.skip(1).map((value) => DropdownMenuItem(value: value, child: Text(value))).toList(),
                onChanged: busy ? null : (value) { if (value != null) setSheetState(() => topic = value); },
              ),
              const SizedBox(height: 12),
              TextField(controller: description, maxLength: 160, maxLines: 3, textDirection: TextDirection.rtl,
                style: const TextStyle(color: Colors.white), decoration: _roomInputDecoration('وصف قصير (اختياري)')),
              OutlinedButton.icon(
                onPressed: busy ? null : () async {
                  final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 88);
                  if (picked == null) return;
                  final ext = picked.name.split('.').last.toLowerCase();
                  if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
                    setSheetState(() => errorText = 'الصيغ المدعومة JPG وPNG وWEBP فقط.');
                    return;
                  }
                  if ((await picked.length()) > 5 * 1024 * 1024) {
                    setSheetState(() => errorText = 'حجم الصورة يجب ألا يتجاوز 5 ميغابايت.');
                    return;
                  }
                  setSheetState(() { cover = picked; errorText = null; });
                },
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(cover == null ? 'اختيار غلاف من الهاتف' : 'تم اختيار ' + cover!.name),
                style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
              ),
              if (errorText != null) Padding(padding: const EdgeInsets.only(bottom: 10),
                child: Text(errorText!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent))),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: busy ? null : () async {
                  if (title.text.trim().isEmpty) {
                    setSheetState(() => errorText = 'اسم الغرفة مطلوب.');
                    return;
                  }
                  setSheetState(() { busy = true; errorText = null; });
                  try {
                    String? coverUrl;
                    String? uploadedStoragePath;
                    if (cover != null) {
                      final bytes = await cover!.readAsBytes();
                      final ext = cover!.name.split('.').last.toLowerCase();
                      final normalized = ext == 'jpeg' ? 'jpg' : ext;
                      final mime = normalized == 'png' ? 'image/png' : normalized == 'webp' ? 'image/webp' : 'image/jpeg';
                      final storagePath = user.id + '/rooms/' + DateTime.now().microsecondsSinceEpoch.toString() + '.' + normalized;
                      final uploaded = await client.storage.from('hamsat-media').uploadBinary(
                        storagePath, bytes, fileOptions: FileOptions(contentType: mime, upsert: false));
                      uploadedStoragePath = uploaded;
                      coverUrl = client.storage.from('hamsat-media').getPublicUrl(uploaded);
                    }
                    try {
                      await client.rpc('create_owned_room', params: {
                        'p_title': title.text.trim(),
                        'p_topic': topic,
                        'p_description': description.text.trim(),
                        'p_cover_url': coverUrl,
                      });
                    } catch (_) {
                      if (uploadedStoragePath != null) {
                        try {
                          await client.storage.from('hamsat-media').remove([uploadedStoragePath]);
                        } catch (_) {
                          // A cleanup failure must not hide the room-creation error.
                        }
                      }
                      rethrow;
                    }
                    if (mounted) setState(() => _hasOwnedRoom = true);
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    await _refresh();
                    _showNotice('تم إنشاء الغرفة بنجاح.');
                  } catch (error) {
                    setSheetState(() { busy = false; errorText = error.toString(); });
                  }
                },
                style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold,
                  foregroundColor: HamsatColors.surfaceDeep, padding: const EdgeInsets.symmetric(vertical: 14)),
                child: busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('إنشاء الغرفة', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
        ),
      ),
    );
    title.dispose();
    description.dispose();
  }

  InputDecoration _roomInputDecoration(String label) => InputDecoration(
    labelText: label, labelStyle: const TextStyle(color: HamsatColors.muted),
    filled: true, fillColor: HamsatColors.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .25))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .25))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: HamsatColors.gold)),
  );

  void _showNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, textDirection: TextDirection.rtl),
      backgroundColor: HamsatColors.surface,
    ));
  }

  Widget _officialHomeHighlights() => Padding(
    padding: const EdgeInsets.fromLTRB(13, 3, 13, 5),
    child: Column(
      children: [
        SizedBox(
          height: 142,
          child: PageView(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const HamsatTasksScreen(),
                )),
                child: _homeFeatureBanner(
                kicker: 'HAMSAT · WEEKLY STAR',
                title: 'نجوم همسات الأسبوعية',
                subtitle: 'فعاليات وتحديات وغرف مميزة بانتظارك',
                action: 'اكتشفي الفعالية',
                symbol: '✦',
                colors: const [Color(0xFF49351D), Color(0xFF17110A)],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const HamsatTasksScreen(),
                )),
                child: _homeFeatureBanner(
                kicker: 'HAMSAT · ACTIVITIES',
                title: 'مساحتك تبدأ بلحظة',
                subtitle: 'انضمي إلى الأنشطة واكتشفي مجتمع همسات',
                action: 'عرض الأنشطة',
                symbol: '♛',
                colors: const [Color(0xFF3B2B18), Color(0xFF17110A)],
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(19),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const HamsatFamilyScreen(),
                )),
                child: _homeFeatureBanner(
                kicker: 'HAMSAT · COMMUNITY',
                title: 'عائلتك وأصدقاؤك',
                subtitle: 'اكتشفي الروابط والمساحات المشتركة',
                action: 'اكتشفي المزيد',
                symbol: '❖',
                colors: const [Color(0xFF49351D), HamsatColors.background],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 11),
        Row(
          textDirection: TextDirection.rtl,
          children: [
            Expanded(child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const HamsatCharismaRankingScreen(),
              )),
              child: _homeRankTile('الكاريزما', '✧', 'ترتيب أعضاء همسات'),
            )),
            const SizedBox(width: 8),
            Expanded(child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const HamsatCpScreen(),
              )),
              child: _homeRankTile('قائمة CP', '♡', 'المساحات المشتركة'),
            )),
            const SizedBox(width: 8),
            Expanded(child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const HamsatFamilyScreen(),
              )),
              child: _homeRankTile('العائلة', '♛', 'العائلات والأصدقاء'),
            )),
          ],
        ),
      ],
    ),
  );

  Widget _homeFeatureBanner({
    required String kicker,
    required String title,
    required String subtitle,
    required String action,
    required String symbol,
    required List<Color> colors,
  }) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 1),
    padding: const EdgeInsets.fromLTRB(17, 13, 17, 12),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: colors,
      ),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .55)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 14, offset: const Offset(0, 5))],
    ),
    child: Stack(
      children: [
        Positioned(left: 8, top: -15, child: Text(symbol,
          style: TextStyle(color: HamsatColors.gold.withValues(alpha: .22), fontSize: 82, fontWeight: FontWeight.w900))),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(kicker, style: const TextStyle(color: HamsatColors.gold, fontSize: 8, letterSpacing: 1.1, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: Color(0xFFD8E4F3), fontSize: 10, fontWeight: FontWeight.w600)),
            const Spacer(),
            Row(children: [
              Text(action, style: const TextStyle(color: HamsatColors.gold, fontSize: 10, fontWeight: FontWeight.w900)),
              const SizedBox(width: 5),
              const Icon(Icons.arrow_back_rounded, color: HamsatColors.gold, size: 14),
            ]),
          ],
        ),
      ],
    ),
  );

  Widget _homeRankTile(String title, String symbol, String subtitle) => Container(
    height: 86,
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF49351D), Color(0xFF17110A)],
      ),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .3)),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(symbol, style: const TextStyle(color: HamsatColors.gold, fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(title, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900)),
        const SizedBox(height: 2),
        Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFB7C8DF), fontSize: 7, fontWeight: FontWeight.w600)),
      ],
    ),
  );

  // Integrated bottom navigation: occupies its own layout space and never
  // overlays the room list or the other tab contents.
  Widget _bottomNavigation() => SafeArea(
        top: false,
        child: Container(
          height: 70,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: HamsatColors.surface,
            borderRadius: BorderRadius.circular(34),
            border: Border.all(color: const Color(0xFF8E713B), width: 1.2),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .42), blurRadius: 22, offset: const Offset(0, 6)),
              BoxShadow(color: HamsatColors.gold.withValues(alpha: .08), blurRadius: 10, spreadRadius: -3),
            ],
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Row(
              children: [
                _navItem('rooms', 'الغرف', 0),
                _navItem('moments', 'لحظات', 1),
                _navItem('messages', 'الرسائل', 2),
                _navItem('profile', 'خاصتي', 3),
              ],
            ),
          ),
        ),
      );

  Widget _navItem(String iconName, String label, int tab) {
    final active = _selectedTab == tab;
    final assetPath = switch (iconName) {
      'rooms' => 'assets/hamsat_catalog/icons/app/الغرفPicsart_26-12-10_23-51-56-985.png',
      'moments' => 'assets/hamsat_catalog/icons/app/لحظات Picsart_26-12-10_23-57-39-226.png',
      'messages' => 'assets/hamsat_catalog/icons/app/الرسائل Picsart_26-12-10_23-53-27-218.png',
      'profile' => 'assets/hamsat_catalog/icons/app/خاصتي Picsart_26-12-10_23-55-02-448.png',
      _ => '',
    };
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () {
          if (_selectedTab != tab) setState(() => _selectedTab = tab);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (assetPath.isNotEmpty)
                Image.asset(
                  assetPath,
                  width: active ? 37 : 32,
                  height: active ? 37 : 32,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      HamsatSvgIcon(name: iconName, size: active ? 37 : 32),
                )
              else
                HamsatSvgIcon(name: iconName, size: active ? 37 : 32),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                  color: active ? HamsatColors.gold : HamsatColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
    child: Row(
      children: [
        Container(
          width: 46, height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HamsatColors.gold.withValues(alpha: .12),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .42)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/auth/hamsat-logo.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.graphic_eq_rounded,
              color: HamsatColors.gold,
              size: 25,
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HAMSAT', style: TextStyle(
              color: HamsatColors.gold, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2,
            )),
            SizedBox(height: 2),
            Text('مساحتك للصوت واللقاء', style: TextStyle(color: Color(0xFFB8C8DD), fontSize: 12)),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'البحث عن الأعضاء',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const HamsatSearchScreen(),
          )),
          icon: const Icon(Icons.search_rounded, color: HamsatColors.gold, size: 23),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 38, height: 42),
        ),
        IconButton(
          tooltip: 'الإشعارات',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => const HamsatNotificationsScreen(),
          )),
          icon: const Icon(Icons.notifications_none_rounded, color: HamsatColors.gold, size: 23),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints.tightFor(width: 38, height: 42),
        ),
        if (!_hasOwnedRoom)
          IconButton(
            tooltip: 'إنشاء غرفة',
            onPressed: _createRoom,
            icon: const Icon(Icons.add_circle_outline_rounded, color: HamsatColors.gold, size: 25),
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 38, height: 42),
          ),
      ],
    ),
  );

  Widget _searchBox() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: TextField(
      controller: _search,
      textDirection: TextDirection.rtl,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'ابحث عن غرفة أو معرّف أو اسم عضو...',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: HamsatColors.gold),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'مسح البحث',
                onPressed: _search.clear,
                icon: const Icon(Icons.close_rounded, color: HamsatColors.muted),
              ),
        filled: true,
        fillColor: HamsatColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .18))),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: HamsatColors.gold.withValues(alpha: .18))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: HamsatColors.gold)),
      ),
    ),
  );

  Widget _roomSortPicker() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          children: [
            _sortChip('الأكثر نشاطاً', 'popular'),
            const SizedBox(width: 7),
            _sortChip('الأحدث', 'new'),
          ],
        ),
      );

  Widget _sortChip(String label, String value) {
    final active = _roomSort == value;
    return ChoiceChip(
      label: Text(label),
      selected: active,
      onSelected: (_) => setState(() => _roomSort = value),
      selectedColor: HamsatColors.gold,
      backgroundColor: HamsatColors.surface,
      labelStyle: TextStyle(
        color: active ? const Color(0xFF171109) : const Color(0xFFB9A98E),
        fontSize: 10,
        fontWeight: FontWeight.w800,
      ),
      side: BorderSide(color: HamsatColors.gold.withValues(alpha: .35)),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 6),
    );
  }

  Widget _countryPicker() {
    return FutureBuilder<List<_Room>>(
      future: _roomsFuture,
      builder: (context, snapshot) {
        final countries = (snapshot.data ?? [])
            .map((room) => room.ownerCountry.trim())
            .where((country) => country.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
        if (countries.isEmpty) return const SizedBox(height: 8);
        final options = ['all', ...countries];
        return SizedBox(
          height: 43,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            scrollDirection: Axis.horizontal,
            itemCount: options.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final country = options[index];
              final active = _country == country;
              return ChoiceChip(
                label: Text(country == 'all' ? 'كل الدول' : country),
                selected: active,
                onSelected: (_) => setState(() => _country = country),
                selectedColor: HamsatColors.gold,
                backgroundColor: HamsatColors.surface,
                labelStyle: TextStyle(
                  color: active ? const Color(0xFF171109) : const Color(0xFFB9A98E),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
                side: BorderSide(color: HamsatColors.gold.withValues(alpha: .35)),
                showCheckmark: false,
                padding: const EdgeInsets.symmetric(horizontal: 9),
              );
            },
          ),
        );
      },
    );
  }

  Widget _topicPicker() => SizedBox(
    height: 54,
    child: ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      scrollDirection: Axis.horizontal,
      itemCount: _topics.length,
      separatorBuilder: (_, __) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final topic = _topics[index];
        final active = _topic == topic;
        return ChoiceChip(
          label: Text(topic),
          selected: active,
          onSelected: (_) => setState(() => _topic = topic),
          selectedColor: HamsatColors.gold,
          backgroundColor: HamsatColors.surface,
          labelStyle: TextStyle(
            color: active ? const Color(0xFF171109) : const Color(0xFFD8CDB8),
            fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
          side: BorderSide(color: HamsatColors.gold.withValues(alpha: active ? .8 : .2)),
          showCheckmark: false,
          padding: const EdgeInsets.symmetric(horizontal: 8),
        );
      },
    ),
  );

  Widget _roomCard(_Room room, {int rank = 0}) => Material(
        color: HamsatColors.surface,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () async {
            // Recent-room history is best-effort: a local history failure must
            // never prevent the user from opening a room.
            try {
              await HamsatRecentRoomsService.remember({
                'id': room.id,
                'title': room.title,
                'topic': room.topic,
                'coverUrl': room.coverUrl,
                'emoji': room.emoji,
                'ownerId': room.ownerId,
                'ownerName': room.ownerName,
              });
            } catch (_) {
              // Room navigation is independent from recent-room persistence.
            }
            if (!context.mounted) return;
            await Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => HamsatVoiceRoomScreen(
                roomId: room.id,
                title: room.title,
                ownerId: room.ownerId,
                seatLimit: room.seats,
              ),
            ));
          },
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFB18A43), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .30),
                  blurRadius: 13,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (room.coverUrl != null && room.coverUrl!.startsWith('https://'))
                  Image.network(
                    room.coverUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _coverFallback(room),
                  )
                else
                  _coverFallback(room),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x290A0703),
                        Color(0x080A0703),
                        Color(0xE0000000),
                      ],
                      stops: [0, .38, 1],
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  right: 9,
                  child: _pill(Icons.graphic_eq_rounded, room.topic),
                ),
                if (rank > 0 && rank <= 3)
                  Positioned(
                    top: 8,
                    left: 9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF5B727), Color(0xFF8C5304)],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(color: const Color(0xFFFFF380).withValues(alpha: .8)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .35),
                            blurRadius: 7,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        '♛ $rank',
                        style: const TextStyle(
                          color: Color(0xFF1B1206),
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(10, 27, 10, 10),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xE8000000)],
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                room.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                  shadows: [Shadow(color: Colors.black87, blurRadius: 5)],
                                ),
                              ),
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  const Icon(Icons.people_alt_rounded,
                                      color: Color(0xFFF4E7CE), size: 12),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '${room.memberCount} متواجد',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Color(0xFFF4E7CE),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          width: 31,
                          height: 31,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: HamsatColors.surface,
                            border: Border.all(color: HamsatColors.gold, width: 1.5),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .45),
                                blurRadius: 7,
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: room.ownerAvatarUrl != null &&
                                  room.ownerAvatarUrl!.startsWith('https://')
                              ? Image.network(
                                  room.ownerAvatarUrl!,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Center(
                                    child: Text(
                                      room.ownerName.isNotEmpty
                                          ? room.ownerName.substring(0, 1)
                                          : '✦',
                                      style: const TextStyle(
                                        color: HamsatColors.gold,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                )
                              : Center(
                                  child: Text(
                                    room.ownerName.isNotEmpty
                                        ? room.ownerName.substring(0, 1)
                                        : '✦',
                                    style: const TextStyle(
                                      color: HamsatColors.gold,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _coverFallback(_Room room) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF49351D), HamsatColors.background],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
    ),
    child: Stack(children: [
      Positioned(left: 22, top: 16, child: Icon(Icons.graphic_eq, size: 76,
        color: HamsatColors.gold.withValues(alpha: .12))),
      Center(child: Text(room.emoji, style: const TextStyle(fontSize: 54))),
      Positioned(right: 13, top: 12, child: _pill(Icons.circle, room.topic)),
    ]),
  );

  Widget _pill(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.black.withValues(alpha: .30),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 12, color: HamsatColors.gold),
      const SizedBox(width: 4),
      Text(label, style: const TextStyle(color: Color(0xFFE7D9BB), fontSize: 10)),
    ]),
  );

  Widget _message(String title, String body, {required IconData icon}) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: HamsatColors.gold, size: 42),
        const SizedBox(height: 14),
        Text(title, style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        Text(body, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .58), height: 1.6)),
      ]),
    ),
  );
}

class _Room {
  const _Room({
    required this.id,
    required this.ownerId,
    required this.publicId,
    required this.title,
    required this.topic,
    required this.description,
    required this.coverUrl,
    required this.emoji,
    required this.seats,
    required this.createdAt,
    required this.ownerName,
    required this.ownerAvatarUrl,
    required this.ownerCountry,
    required this.memberCount,
  });

  final String id;
  final String ownerId;
  final String publicId;
  final String title;
  final String topic;
  final String description;
  final String emoji;
  final String? coverUrl;
  final int seats;
  final int createdAt;
  final String ownerName;
  final String? ownerAvatarUrl;
  final String ownerCountry;
  final int memberCount;
}
