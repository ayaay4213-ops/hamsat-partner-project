import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../web_shell/presentation/hamsat_web_app.dart';
import '../../moments/presentation/hamsat_moments_screen.dart';
import '../../messages/presentation/hamsat_inbox_screen.dart';
import '../../profile/presentation/hamsat_profile_screen.dart';
import '../../voice/presentation/hamsat_voice_room_screen.dart';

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

  static const _topics = ['الكل', 'عام', 'تعارف', 'دردشة', 'ألعاب', 'موسيقى'];

  @override
  void initState() {
    super.initState();
    _roomsFuture = _loadRooms();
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
    final response = await client.from('rooms').select('*')
        .order('created_at', ascending: false).limit(200);
    final rows = List<Map<String, dynamic>>.from(response);
    if (rows.isEmpty) return [];

    final ownerIds = rows.map((r) => r['owner_id']).whereType<String>().toSet().toList();
    final profilesResponse = ownerIds.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(await client.from('profiles')
            .select('id,public_id,display_name,handle,avatar_url,country,vip_level')
            .inFilter('id', ownerIds));
    final profiles = {for (final p in profilesResponse) p['id']: p};

    final presenceResponse = await client.rpc('get_public_room_presence');
    final presenceRows = presenceResponse is List
        ? List<Map<String, dynamic>>.from(presenceResponse)
        : <Map<String, dynamic>>[];
    final presence = {
      for (final p in presenceRows) p['room_id']: (p['active_count'] as num?)?.toInt() ?? 0,
    };

    return rows.map((row) {
      final owner = profiles[row['owner_id']] ?? <String, dynamic>{};
      return _Room(
        id: row['id']?.toString() ?? '',
        ownerId: row['owner_id']?.toString() ?? '',
        publicId: 'ROOM-${(row['public_id'] ?? '').toString().padLeft(6, '0')}',
        title: (row['title'] ?? 'غرفة همسات').toString(),
        topic: (row['topic'] ?? 'عام').toString(),
        description: (row['description'] ?? '').toString(),
        coverUrl: row['cover_url']?.toString(),
        emoji: (row['room_emoji'] ?? '🎙️').toString(),
        seats: (row['seat_limit'] as num?)?.toInt() ?? 12,
        members: presence[row['id']] ?? 0,
        ownerName: (owner['display_name'] ?? 'عضو').toString(),
        ownerAvatar: owner['avatar_url']?.toString(),
      );
    }).toList();
  }

  Future<void> _refresh() async {
    final next = _loadRooms();
    setState(() => _roomsFuture = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: HamsatColors.gold,
          backgroundColor: const Color(0xFF211A12),
          onRefresh: _refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _header()),
              SliverToBoxAdapter(child: _searchBox()),
              SliverToBoxAdapter(child: _topicPicker()),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 12),
                  child: Row(
                    children: [
                      const Text('الغرف الصوتية', style: TextStyle(
                        color: Color(0xFFF4E7CC), fontSize: 19, fontWeight: FontWeight.w700,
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
                  final query = _search.text.trim().toLowerCase();
                  final rooms = (snapshot.data ?? []).where((room) {
                    final topicMatches = _topic == 'الكل' || room.topic == _topic;
                    final textMatches = query.isEmpty ||
                        room.title.toLowerCase().contains(query) ||
                        room.topic.toLowerCase().contains(query) ||
                        room.publicId.toLowerCase().contains(query);
                    return topicMatches && textMatches;
                  }).toList();
                  if (rooms.isEmpty) {
                    return SliverFillRemaining(
                      hasScrollBody: false,
                      child: _message('لا توجد غرف مطابقة', 'جرّبي تصنيفاً آخر أو كلمة بحث مختلفة.',
                          icon: Icons.meeting_room_outlined),
                    );
                  }
                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                    sliver: SliverList.separated(
                      itemCount: rooms.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 13),
                      itemBuilder: (context, index) => _roomCard(rooms[index]),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _bottomNavigation(),
    );
  }

  Widget _bottomNavigation() => Container(
    decoration: BoxDecoration(
      color: const Color(0xFF17120D),
      border: Border(top: BorderSide(color: HamsatColors.gold.withValues(alpha: .20))),
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Row(
          children: [
            _navItem(Icons.meeting_room_rounded, 'الغرف', true, null),
            _navItem(Icons.auto_awesome_rounded, 'لحظات', false, '/moments'),
            _navItem(Icons.chat_bubble_outline_rounded, 'الرسائل', false, '/inbox'),
            _navItem(Icons.person_outline_rounded, 'خاصتي', false, '/me'),
          ],
        ),
      ),
    ),
  );

  Widget _navItem(IconData icon, String label, bool active, String? route) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: active ? null : () {
            if (route == null) return;
            Navigator.of(context).push(MaterialPageRoute(
              builder: (_) {
                if (route == '/moments') {
                  return HamsatMomentsScreen(session: widget.session);
                }
                if (route == '/inbox') return const HamsatInboxScreen();
                if (route == '/me') return HamsatProfileScreen(session: widget.session);
                return HamsatWebApp(
                  session: widget.session,
                  initialRoute: route,
                );
              },
            ));
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 22,
                  color: active ? HamsatColors.gold : const Color(0xFF9D927F)),
                const SizedBox(height: 3),
                Text(label, style: TextStyle(
                  fontSize: 10,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? HamsatColors.gold : const Color(0xFFB8AA91),
                )),
              ],
            ),
          ),
        ),
      );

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
          child: const Icon(Icons.graphic_eq_rounded, color: HamsatColors.gold, size: 25),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('HAMSAT', style: TextStyle(
              color: HamsatColors.gold, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 2,
            )),
            SizedBox(height: 2),
            Text('مساحتك للصوت واللقاء', style: TextStyle(color: Color(0xFFB8AA91), fontSize: 12)),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'خدمات همسات الحالية',
          onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => HamsatWebApp(session: widget.session),
          )),
          icon: const Icon(Icons.apps_rounded, color: Color(0xFFD8C69F)),
        ),
        IconButton(
          tooltip: 'تحديث الغرف',
          onPressed: _refresh,
          icon: const Icon(Icons.refresh_rounded, color: Color(0xFFD8C69F)),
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
        hintText: 'ابحث عن غرفة أو معرّف...',
        hintStyle: TextStyle(color: Colors.white.withValues(alpha: .42), fontSize: 13),
        prefixIcon: const Icon(Icons.search_rounded, color: HamsatColors.gold),
        filled: true,
        fillColor: const Color(0xFF1C1711),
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
          backgroundColor: const Color(0xFF211A12),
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

  Widget _roomCard(_Room room) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(19),
      gradient: const LinearGradient(
        begin: Alignment.topRight, end: Alignment.bottomLeft,
        colors: [Color(0xFF302416), Color(0xFF19140F)],
      ),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .22)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .18), blurRadius: 16, offset: const Offset(0, 7))],
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(19),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HamsatVoiceRoomScreen(
          roomId: room.id, title: room.title, ownerId: room.ownerId, seatLimit: room.seats,
        ),
      )),
      child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          child: SizedBox(
            height: 132,
            child: room.coverUrl != null && room.coverUrl!.startsWith('https://')
              ? Image.network(room.coverUrl!, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _coverFallback(room))
              : _coverFallback(room),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: const Color(0xFF49371E),
                backgroundImage: room.ownerAvatar != null ? NetworkImage(room.ownerAvatar!) : null,
                child: room.ownerAvatar == null ? const Icon(Icons.person, color: HamsatColors.gold, size: 19) : null,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(room.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 3),
                  Text('${room.ownerName}  •  ${room.publicId}',
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withValues(alpha: .55), fontSize: 10)),
                ]),
              ),
              const SizedBox(width: 8),
              _pill(Icons.headphones_rounded, '${room.members}'),
              const SizedBox(width: 6),
              _pill(Icons.mic_none_rounded, '${room.seats}'),
            ],
          ),
        ),
      ],
    ),
    ),
  );

  Widget _coverFallback(_Room room) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFF49371E), Color(0xFF1A1711)],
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
        Text(title, style: const TextStyle(color: Color(0xFFF4E7CC), fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 7),
        Text(body, textAlign: TextAlign.center, style: TextStyle(color: Colors.white.withValues(alpha: .58), height: 1.6)),
      ]),
    ),
  );
}

class _Room {
  const _Room({
    required this.id, required this.ownerId, required this.publicId, required this.title, required this.topic,
    required this.description, required this.coverUrl, required this.emoji,
    required this.seats, required this.members, required this.ownerName, required this.ownerAvatar,
  });

  final String id, ownerId, publicId, title, topic, description, emoji, ownerName;
  final String? coverUrl, ownerAvatar;
  final int seats, members;
}
