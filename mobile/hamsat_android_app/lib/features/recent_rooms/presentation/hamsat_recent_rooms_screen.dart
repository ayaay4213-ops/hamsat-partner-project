import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../../voice/presentation/hamsat_voice_room_screen.dart';
import '../data/recent_rooms_service.dart';

class HamsatRecentRoomsScreen extends StatefulWidget {
  const HamsatRecentRoomsScreen({super.key});

  @override
  State<HamsatRecentRoomsScreen> createState() => _HamsatRecentRoomsScreenState();
}

class _HamsatRecentRoomsScreenState extends State<HamsatRecentRoomsScreen> {
  late Future<List<Map<String, dynamic>>> _rooms;

  @override
  void initState() {
    super.initState();
    _rooms = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    final history = await HamsatRecentRoomsService.read();
    if (history.isEmpty) return [];
    final ids = history.map((item) => item['id'].toString()).toList();
    final rows = await HamsatSupabase.client.from('rooms')
      .select('id,title,topic,description,cover_url,room_emoji,owner_id,seat_limit')
      .inFilter('id', ids);
    final byId = {for (final row in rows) row['id'].toString(): row};
    return history.map((entry) {
      final current = byId[entry['id'].toString()];
      return {
        ...entry,
        'available': current != null,
        if (current != null) ...current,
      };
    }).toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _rooms = next);
    await next;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('غرفي الأخيرة'),
      backgroundColor: HamsatColors.background,
      foregroundColor: const Color(0xFFF4E7CC),
      actions: [
        IconButton(
          tooltip: 'مسح السجل',
          onPressed: () async {
            await HamsatRecentRoomsService.clear();
            await _refresh();
          },
          icon: const Icon(Icons.delete_outline),
        ),
      ],
    ),
    body: RefreshIndicator(
      color: HamsatColors.gold,
      onRefresh: _refresh,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: _rooms,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return ListView(children: [
              const SizedBox(height: 90),
              Center(child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('تعذّر تحميل سجل الغرف\n${snapshot.error}',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
              )),
            ]);
          }
          final rooms = snapshot.data ?? [];
          if (rooms.isEmpty) {
            return ListView(children: const [
              SizedBox(height: 110),
              Icon(Icons.history, color: HamsatColors.gold, size: 48),
              SizedBox(height: 12),
              Center(child: Text('لم تزري أي غرفة بعد',
                style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 17))),
              SizedBox(height: 6),
              Center(child: Text('الغرف التي تدخلينها ستظهر هنا تلقائياً.',
                style: TextStyle(color: Colors.white54))),
            ]);
          }
          return ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: rooms.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final room = rooms[index];
              final available = room['available'] == true;
              final visited = DateTime.tryParse(room['visitedAt']?.toString() ?? '');
              final title = (room['title'] ?? 'غرفة همسات').toString();
              final cover = room['cover_url']?.toString() ?? room['coverUrl']?.toString();
              return Material(
                color: const Color(0xFF251D13),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 58, height: 58,
                      child: cover != null && cover.isNotEmpty
                        ? Image.network(cover, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.mic, color: HamsatColors.gold))
                        : const ColoredBox(color: Color(0xFF49351C),
                            child: Icon(Icons.mic, color: HamsatColors.gold)),
                    ),
                  ),
                  title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
                  subtitle: Text(
                    '${room['topic'] ?? 'عام'} · ${visited == null ? 'زرتها سابقاً' : visited.toLocal().toString().substring(0, 16)}'
                    '${available ? '' : ' · غير متاحة الآن'}',
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  trailing: Icon(available ? Icons.arrow_forward_ios : Icons.history,
                    color: available ? HamsatColors.gold : Colors.white30, size: 16),
                  onTap: !available ? null : () {
                    Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => HamsatVoiceRoomScreen(
                        roomId: room['id'].toString(),
                        title: title,
                        ownerId: room['owner_id'].toString(),
                        seatLimit: (room['seat_limit'] as num?)?.toInt() ?? 12,
                      ),
                    ));
                  },
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
