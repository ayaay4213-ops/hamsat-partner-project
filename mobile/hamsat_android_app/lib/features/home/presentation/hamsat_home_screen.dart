import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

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
  int _selectedTab = 0;

  static const _topics = ['الكل', 'عام', 'دردشة', 'شعر وأدب', 'موسيقى', 'تقنية', 'رياضة', 'تعارف', 'ألعاب'];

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

    return rows.map((row) {
      final publicNumber = row['public_id']?.toString() ?? '';
      return _Room(
        id: row['id']?.toString() ?? '',
        ownerId: row['owner_id']?.toString() ?? '',
        publicId: 'ROOM-${publicNumber.padLeft(6, '0')}',
        title: (row['title'] ?? 'غرفة همسات').toString(),
        topic: (row['topic'] ?? 'عام').toString(),
        description: (row['description'] ?? '').toString(),
        coverUrl: row['cover_url']?.toString(),
        emoji: (row['room_emoji'] ?? '🎙️').toString(),
        seats: (row['seat_limit'] as num?)?.toInt() ?? 12,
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
      backgroundColor: const Color(0xFF19140F),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, MediaQuery.of(context).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
              const Text('غرفة جديدة', textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 20, fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              TextField(controller: title, maxLength: 50, textDirection: TextDirection.rtl,
                style: const TextStyle(color: Colors.white), decoration: _roomInputDecoration('عنوان الغرفة')),
              DropdownButtonFormField<String>(
                value: topic, dropdownColor: const Color(0xFF211A12),
                style: const TextStyle(color: Color(0xFFF4E7CC)),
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
                    if (cover != null) {
                      final bytes = await cover!.readAsBytes();
                      final ext = cover!.name.split('.').last.toLowerCase();
                      final normalized = ext == 'jpeg' ? 'jpg' : ext;
                      final mime = normalized == 'png' ? 'image/png' : normalized == 'webp' ? 'image/webp' : 'image/jpeg';
                      final storagePath = user.id + '/rooms/' + DateTime.now().microsecondsSinceEpoch.toString() + '.' + normalized;
                      final uploaded = await client.storage.from('hamsat-media').uploadBinary(
                        storagePath, bytes, fileOptions: FileOptions(contentType: mime, upsert: false));
                      coverUrl = client.storage.from('hamsat-media').getPublicUrl(uploaded);
                    }
                    await client.rpc('create_owned_room', params: {
                      'p_title': title.text.trim(),
                      'p_topic': topic,
                      'p_description': description.text.trim(),
                      'p_cover_url': coverUrl,
                    });
                    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                    await _refresh();
                    _showNotice('تم إنشاء الغرفة بنجاح.');
                  } catch (error) {
                    setSheetState(() { busy = false; errorText = error.toString(); });
                  }
                },
                style: FilledButton.styleFrom(backgroundColor: HamsatColors.gold,
                  foregroundColor: const Color(0xFF171109), padding: const EdgeInsets.symmetric(vertical: 14)),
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
    labelText: label, labelStyle: const TextStyle(color: Color(0xFFB8AA91)),
    filled: true, fillColor: const Color(0xFF211A12),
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
      backgroundColor: const Color(0xFF302416),
    ));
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
            _navItem(Icons.meeting_room_rounded, 'الغرف', _selectedTab == 0, null),
            _navItem(Icons.auto_awesome_rounded, 'لحظات', _selectedTab == 1, '/moments'),
            _navItem(Icons.chat_bubble_outline_rounded, 'الرسائل', _selectedTab == 2, '/inbox'),
            _navItem(Icons.person_outline_rounded, 'خاصتي', _selectedTab == 3, '/me'),
          ],
        ),
      ),
    ),
  );

  Widget _navItem(IconData icon, String label, bool active, String? route) =>
      Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            final nextTab = switch (route) {
              '/moments' => 1,
              '/inbox' => 2,
              '/me' => 3,
              _ => 0,
            };
            if (_selectedTab != nextTab) {
              setState(() => _selectedTab = nextTab);
            }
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
          tooltip: 'إنشاء غرفة',
          onPressed: _createRoom,
          icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFFD8C69F)),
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
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF302416), Color(0xFF19140F)],
      ),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .22)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .18),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(19),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => HamsatVoiceRoomScreen(
          roomId: room.id,
          title: room.title,
          ownerId: room.ownerId,
          seatLimit: room.seats,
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
                  ? Image.network(
                      room.coverUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _coverFallback(room),
                    )
                  : _coverFallback(room),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    room.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFF4E7CC),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: HamsatColors.gold.withValues(alpha: .14),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: HamsatColors.gold.withValues(alpha: .55),
                    ),
                  ),
                  child: const Icon(
                    Icons.login_rounded,
                    color: HamsatColors.gold,
                    size: 20,
                  ),
                ),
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
    required this.id,
    required this.ownerId,
    required this.publicId,
    required this.title,
    required this.topic,
    required this.description,
    required this.coverUrl,
    required this.emoji,
    required this.seats,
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
}
