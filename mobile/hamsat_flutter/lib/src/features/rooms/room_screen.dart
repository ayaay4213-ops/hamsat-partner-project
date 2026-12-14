import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.roomId, required this.roomTitle});
  final String roomId;
  final String roomTitle;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final _client = HamsatSupabase.client;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Map<String, dynamic>? _room;
  List<Map<String, dynamic>> _seats = [];
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;
  RealtimeChannel? _channel;
  Timer? _refreshTimer;
  String? get _userId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _enterRoom();
  }

  Future<void> _enterRoom() async {
    try {
      final result = await _client.from('rooms').select(
        'id,public_id,owner_id,title,topic,description,cover_url,room_emoji,seat_limit,seat_layout',
      ).eq('id', widget.roomId).single();
      _room = result;
      await _client.rpc('join_room_presence', params: {'p_room_id': widget.roomId});
      await _loadRoomContent();
      _channel = _client.channel('flutter-room-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_seats',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
          callback: (_) => _loadSeats(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_messages',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'room_id', value: widget.roomId),
          callback: (_) => _loadMessages(),
        )
        ..subscribe();
      _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) async {
        try {
          await _client.rpc('heartbeat_room_presence', params: {'p_room_id': widget.roomId});
        } catch (_) {}
      });
      if (mounted) setState(() { _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _loadRoomContent() async {
    await Future.wait([_loadSeats(), _loadMessages()]);
  }

  Future<void> _loadSeats() async {
    final rows = await _client.from('room_seats')
      .select('seat_no,user_id,seated_at')
      .eq('room_id', widget.roomId)
      .order('seat_no');
    final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      await _client.from('profiles').select('id,handle,display_name,avatar_url,vip_level,color').inFilter('id', ids);
    final byId = {for (final p in profiles) p['id'].toString(): p};
    if (mounted) setState(() => _seats = rows.map((r) => {
      ...r,
      'member': byId[r['user_id'].toString()],
    }).toList());
  }

  Future<void> _loadMessages() async {
    final rows = await _client.from('room_messages')
      .select('id,user_id,body,created_at')
      .eq('room_id', widget.roomId)
      .order('created_at')
      .limit(100);
    final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      await _client.from('profiles').select('id,display_name,color').inFilter('id', ids);
    final byId = {for (final p in profiles) p['id'].toString(): p};
    if (mounted) setState(() => _messages = rows.map((r) => {
      ...r,
      'display_name': byId[r['user_id'].toString()]?['display_name'] ?? 'عضو',
      'color': byId[r['user_id'].toString()]?['color'] ?? '#6B4B2E',
    }).toList());
  }

  Future<void> _takeSeat(int seatNo) async {
    try {
      await _client.rpc('request_room_seat', params: {'p_room_id': widget.roomId, 'p_seat_no': seatNo});
      await _loadSeats();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلب المقعد.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _leaveSeat() async {
    try {
      await _client.rpc('leave_room_seat', params: {'p_room_id': widget.roomId});
      await _loadSeats();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || body.length > 1000 || _sending) return;
    setState(() => _sending = true);
    try {
      await _client.from('room_messages').insert({
        'room_id': widget.roomId,
        'user_id': _userId,
        'body': body,
      });
      _messageController.clear();
      await _loadMessages();
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    final channel = _channel;
    if (channel != null) _client.removeChannel(channel);
    _client.rpc('leave_room_presence', params: {'p_room_id': widget.roomId}).ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    return Scaffold(
      appBar: AppBar(
        title: Text(room?['title']?.toString() ?? widget.roomTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [IconButton(tooltip: 'تحديث', onPressed: _loadRoomContent, icon: const Icon(Icons.refresh))],
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
          ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.error_outline, color: Colors.orangeAccent, size: 42),
              const SizedBox(height: 12),
              const Text('تعذّر دخول الغرفة'),
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              const SizedBox(height: 12),
              FilledButton(onPressed: () { setState(() { _loading = true; _error = null; }); _enterRoom(); }, child: const Text('إعادة المحاولة')),
            ])))
          : Column(children: [
              _RoomInfo(room: room ?? {}, seats: _seats.length),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(children: [
                  const Expanded(child: Text('مقاعد الغرفة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17))),
                  TextButton(onPressed: _leaveSeat, child: const Text('مغادرة المقعد')),
                ]),
              ),
              SizedBox(
                height: 146,
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 1.35),
                  itemCount: (room?['seat_limit'] as num?)?.toInt() ?? 12,
                  itemBuilder: (context, index) {
                    final seatNo = index + 1;
                    final occupied = _seats.where((s) => (s['seat_no'] as num).toInt() == seatNo).firstOrNull;
                    final member = occupied?['member'] as Map<String, dynamic>?;
                    final mine = occupied?['user_id'] == _userId;
                    return InkWell(
                      onTap: occupied == null ? () => _takeSeat(seatNo) : null,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(color: HamsatApp.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: mine ? HamsatApp.gold : Colors.white12)),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(occupied == null ? Icons.add_circle_outline : Icons.person, color: occupied == null ? HamsatApp.teal : HamsatApp.gold, size: 22),
                          const SizedBox(height: 4),
                          Text(member?['display_name']?.toString() ?? 'مقعد $seatNo', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11)),
                        ]),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 20),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Align(alignment: Alignment.centerRight, child: Text('دردشة الغرفة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)))),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length,
                  itemBuilder: (context, index) {
                    final message = _messages[index];
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: RichText(text: TextSpan(children: [
                        TextSpan(text: '${message['display_name']}: ', style: const TextStyle(color: HamsatApp.gold, fontWeight: FontWeight.bold)),
                        TextSpan(text: message['body']?.toString() ?? '', style: const TextStyle(color: Colors.white)),
                      ])),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Row(children: [
                    Expanded(child: TextField(controller: _messageController, maxLength: 1000, decoration: const InputDecoration(counterText: '', hintText: 'اكتبي رسالة للغرفة'))),
                    const SizedBox(width: 8),
                    IconButton.filled(onPressed: _sending ? null : _sendMessage, icon: const Icon(Icons.send)),
                  ]),
                ),
              ),
              Container(width: double.infinity, padding: const EdgeInsets.all(10), color: HamsatApp.surface, child: const Text('الصوت المباشر LiveKit قيد النقل إلى Flutter Native ولم يتم تفعيله بعد.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 11))),
            ]),
    );
  }
}

class _RoomInfo extends StatelessWidget {
  const _RoomInfo({required this.room, required this.seats});
  final Map<String, dynamic> room;
  final int seats;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    color: HamsatApp.surface,
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(room['title']?.toString() ?? 'غرفة همسات', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 4),
      Text('${room['topic'] ?? 'عام'} · ROOM-${(room['public_id'] ?? '').toString().padLeft(6, '0')} · $seats مقعد مشغول', style: const TextStyle(color: Colors.white60, fontSize: 12)),
      if ((room['description'] ?? '').toString().isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(room['description'].toString(), style: const TextStyle(color: Colors.white70)),
      ],
    ]),
  );
}
