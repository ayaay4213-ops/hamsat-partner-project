import 'dart:math' as math;
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import '../../services/hamsat_livekit_audio.dart';
import '../games/room_games_screen.dart';
import '../home/home_screen.dart';
import '../../services/room_mini_controller.dart';
import '../../theme/hamsat_original_assets.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({super.key, required this.roomId, required this.roomTitle});
  final String roomId;
  final String roomTitle;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  final _client = HamsatSupabase.client;
  final _audio = HamsatLiveKitAudio();
  bool _canModerateRoom = false;
  bool _roomAudioMuted = false;
  bool _audioLoading = false;
  bool _audioConnected = false;
  bool _micMuted = true;
  bool _canPublish = false;
  String? _audioError;
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  Map<String, dynamic>? _room;
  List<Map<String, dynamic>> _seats = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _pendingInvitations = [];
  String? _roomBackgroundUrl;
  List<Map<String, dynamic>> _messages = [];
  List<Map<String, dynamic>> _roomActivities = [];
  Map<String, dynamic>? _bomb;
  List<Map<String, dynamic>> _bombLevels = [];
  int _roomDailyRewardAmount = 10;
  bool _roomDailyRewardClaimed = false;
  bool _roomDailyRewardLoading = true;
  bool _roomDailyRewardClaiming = false;
  bool _roomDailyRewardActive = true;
  bool _loading = true;
  bool _sending = false;
  String _roomTab = 'all';
  String? _error;
  RealtimeChannel? _channel;
  Timer? _refreshTimer;
  Timer? _giftOverlayTimer;
  Timer? _roomEmojiOverlayTimer;
  Map<String, dynamic>? _roomEmojiOverlay;
  Timer? _giftCannonTimer;
  bool _giftCannonVisible = false;
  Map<String, dynamic>? _roomGiftOverlay;
  final List<Map<String, dynamic>> _roomEffectQueue = [];
  Map<String, dynamic>? _roomEntranceOverlay;
  Timer? _bombCelebrationTimer;
  Map<String, dynamic>? _bombCelebration;
  Timer? _gameActivityTimer;
  Map<String, dynamic>? _gameActivity;
  String _roomTickerText = 'مرحباً بك في غرفة همسات';
  String? get _userId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _enterRoom();
  }

  Future<void> _enterRoom() async {
    var joinedPresence = false;
    try {
      final result = await _client
          .from('rooms')
          .select(
            'id,public_id,owner_id,title,topic,description,cover_url,room_emoji,seat_limit,seat_layout',
          )
          .eq('id', widget.roomId)
          .single();
      _room = result;
      _canModerateRoom = result['owner_id'] == _userId;
      if (!_canModerateRoom) {
        try {
          _canModerateRoom =
              await _client.rpc(
                'has_staff_permission',
                params: {'p_permission': 'room_moderation'},
              ) ==
              true;
        } catch (_) {
          _canModerateRoom = false;
        }
      }
      await _client.rpc(
        'join_room_presence',
        params: {'p_room_id': widget.roomId},
      );
      joinedPresence = true;
      // If the screen was closed while the join request was in flight, undo
      // the late join instead of leaving an invisible member in the room.
      if (!mounted) {
        await _client.rpc(
          'leave_room_presence',
          params: {'p_room_id': widget.roomId},
        );
        return;
      }
      // Match the web client's stale-presence cleanup before rendering the member list.
      await _client.rpc(
        'cleanup_stale_room_presence',
        params: {'p_room_id': widget.roomId},
      );
      await _loadRoomContent();
      await _loadRoomBackground();
      await _loadRoomTicker();
      _connectAudio();
      _channel = _client.channel('flutter-room-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_seats',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _onSeatsChanged(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_seat_invitations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadPendingInvitations(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_activity_events',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (payload) {
            _handleRoomActivity(payload.newRecord);
            _loadMessages();
            _loadBomb();
          },
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_backgrounds',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadRoomBackground(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_members',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadMembers(),
        )
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadMessages(),
        )
        ..subscribe();
      // Publish the currently equipped, still-valid video entrance through the
      // verified server RPC. Its returned payload lets this client animate itself.
      try {
        final entranceResult = await _client.rpc(
          'publish_user_video_entrance',
          params: {'p_room_id': widget.roomId},
        );
        if (entranceResult is Map &&
            entranceResult['published'] == true &&
            entranceResult['event'] is Map) {
          await _handleRoomActivity({
            'event_type': 'user_video_entrance',
            'actor_id': _userId,
            'target_user_id': _userId,
            'payload': Map<String, dynamic>.from(
              entranceResult['event'] as Map,
            ),
          });
        }
      } catch (_) {
        // Keep room entry working if the optional entrance migration is not yet applied.
      }
      await _loadPendingInvitations();
      _refreshTimer = Timer.periodic(const Duration(seconds: 25), (_) async {
        try {
          await _client.rpc(
            'heartbeat_room_presence',
            params: {'p_room_id': widget.roomId},
          );
        } catch (_) {}
      });
      if (mounted)
        setState(() {
          _loading = false;
          _error = null;
        });
    } catch (error) {
      if (joinedPresence) {
        try {
          await _client.rpc(
            'leave_room_presence',
            params: {'p_room_id': widget.roomId},
          );
        } catch (_) {}
      }
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _minimizeRoom() async {
    final roomRoute = ModalRoute.of(context);
    final navigator = Navigator.of(context);
    RoomMiniController.show(widget.roomTitle, () {
      RoomMiniController.hide();
      if (roomRoute != null) {
        navigator.popUntil((route) => identical(route, roomRoute));
      }
    });
    try {
      await navigator.push(
        MaterialPageRoute<void>(builder: (_) => const HomeScreen()),
      );
    } finally {
      RoomMiniController.hide();
    }
  }

  Future<void> _editRoomSettings() async {
    final room = _room;
    if (room == null || room['owner_id'] != _userId) return;
    final title = TextEditingController(text: room['title']?.toString() ?? '');
    final topic = TextEditingController(
      text: room['topic']?.toString() ?? 'عام',
    );
    final description = TextEditingController(
      text: room['description']?.toString() ?? '',
    );
    final seats = TextEditingController(
      text: ((room['seat_limit'] as num?)?.toInt() ?? 12).toString(),
    );
    String layout = room['seat_layout']?.toString() ?? 'grid';
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إعدادات الغرفة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  maxLength: 50,
                  decoration: const InputDecoration(labelText: 'اسم الغرفة'),
                ),
                TextField(
                  controller: topic,
                  maxLength: 20,
                  decoration: const InputDecoration(labelText: 'التصنيف'),
                ),
                TextField(
                  controller: description,
                  maxLength: 160,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'الوصف'),
                ),
                TextField(
                  controller: seats,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'عدد المقاعد (1–15)',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: layout,
                  decoration: const InputDecoration(labelText: 'توزيع المقاعد'),
                  items: const [
                    DropdownMenuItem(value: 'grid', child: Text('شبكة')),
                    DropdownMenuItem(
                      value: 'one-top',
                      child: Text('مقعد علوي واحد'),
                    ),
                    DropdownMenuItem(
                      value: 'two-top',
                      child: Text('مقعدان علويان'),
                    ),
                    DropdownMenuItem(value: 'row', child: Text('صف')),
                  ],
                  onChanged: (value) =>
                      setDialogState(() => layout = value ?? 'grid'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () async {
                final seatLimit = int.tryParse(seats.text);
                if (title.text.trim().isEmpty ||
                    seatLimit == null ||
                    seatLimit < 1 ||
                    seatLimit > 15) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تحققي من الاسم وعدد المقاعد.'),
                    ),
                  );
                  return;
                }
                try {
                  await _client
                      .from('rooms')
                      .update({
                        'title': title.text.trim(),
                        'topic': topic.text.trim().isEmpty
                            ? 'عام'
                            : topic.text.trim(),
                        'description': description.text.trim(),
                        'seat_limit': seatLimit,
                        'seat_layout': layout,
                      })
                      .eq('id', widget.roomId)
                      .eq('owner_id', _userId ?? '');
                  if (context.mounted) Navigator.pop(context, true);
                } catch (error) {
                  if (context.mounted)
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(error.toString())));
                }
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    topic.dispose();
    description.dispose();
    seats.dispose();
    if (saved == true) {
      final fresh = await _client
          .from('rooms')
          .select(
            'id,public_id,owner_id,title,topic,description,cover_url,room_emoji,seat_limit,seat_layout',
          )
          .eq('id', widget.roomId)
          .single();
      if (mounted) setState(() => _room = fresh);
    }
  }

  Future<void> _copyRoomId() async {
    final publicId = _room?['public_id'];
    if (publicId == null) return;
    final roomCode = 'ROOM-${publicId.toString().padLeft(6, '0')}';
    await Clipboard.setData(ClipboardData(text: roomCode));
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تم نسخ رقم الغرفة: $roomCode')));
    }
  }

  Future<void> _connectAudio() async {
    if (_audioLoading || _audioConnected) return;
    if (mounted)
      setState(() {
        _audioLoading = true;
        _audioError = null;
      });
    try {
      await _audio.connect(widget.roomId);
      if (mounted)
        setState(() {
          _audioConnected = _audio.connected;
          _canPublish = _audio.canPublish;
          _micMuted = _audio.muted;
          _audioError = null;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _audioConnected = false;
          _audioError = error.toString();
        });
    } finally {
      if (mounted) setState(() => _audioLoading = false);
    }
  }

  Future<void> _toggleRoomAudio() async {
    final next = !_roomAudioMuted;
    try {
      await _audio.setRoomAudioMuted(next);
      if (mounted) setState(() => _roomAudioMuted = next);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _toggleMic() async {
    try {
      await _audio.setMuted(!_micMuted);
      if (mounted) setState(() => _micMuted = _audio.muted);
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _refreshAudioPermissions() async {
    try {
      await _audio.refreshPermissions(widget.roomId);
      if (mounted)
        setState(() {
          _audioConnected = _audio.connected;
          _canPublish = _audio.canPublish;
          _micMuted = _audio.muted;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _audioConnected = _audio.connected;
          _audioError = error.toString();
        });
    }
  }

  Future<void> _loadRoomContent() async {
    // Core room data must remain available even if the optional bomb feature
    // is temporarily unavailable or its tables/RPC are not accessible.
    await Future.wait([_loadSeats(), _loadMembers(), _loadMessages()]);
    try {
      await _loadBomb();
    } catch (_) {
      if (mounted)
        setState(() {
          _bomb = null;
          _bombLevels = [];
        });
    }
    await _loadRoomDailyReward();
  }

  Future<void> _loadRoomDailyReward() async {
    try {
      final result = await _client.rpc(
        'get_room_daily_reward_status',
        params: {'p_room_id': widget.roomId},
      );
      final status = Map<String, dynamic>.from(result as Map);
      if (mounted)
        setState(() {
          _roomDailyRewardAmount = (status['amount'] as num?)?.toInt() ?? 10;
          _roomDailyRewardClaimed = status['claimed'] == true;
          _roomDailyRewardActive = status['active'] != false;
          _roomDailyRewardLoading = false;
        });
    } catch (_) {
      // Optional reward support must never prevent the room itself from opening.
      if (mounted)
        setState(() {
          _roomDailyRewardLoading = false;
          _roomDailyRewardActive = false;
        });
    }
  }

  Future<void> _claimRoomDailyReward() async {
    if (_roomDailyRewardClaiming ||
        _roomDailyRewardClaimed ||
        _roomDailyRewardLoading ||
        !_roomDailyRewardActive)
      return;
    setState(() => _roomDailyRewardClaiming = true);
    try {
      final result = await _client.rpc(
        'claim_room_daily_reward',
        params: {'p_room_id': widget.roomId},
      );
      final receipt = Map<String, dynamic>.from(result as Map);
      final amount =
          (receipt['amount'] as num?)?.toInt() ?? _roomDailyRewardAmount;
      await _loadRoomDailyReward();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('تم استلام $amount Coins من مكافأة هذه الغرفة.'),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      await _loadRoomDailyReward();
    } finally {
      if (mounted) setState(() => _roomDailyRewardClaiming = false);
    }
  }

  Widget _buildRoomDailyRewardCard() => Container(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xFF211B12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HamsatApp.gold.withValues(alpha: .35)),
    ),
    child: Row(
      children: [
        const Icon(Icons.card_giftcard, color: HamsatApp.gold, size: 27),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'مكافأة الغرفة اليومية',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                _roomDailyRewardLoading
                    ? 'جارٍ التحقق من مكافأتك...'
                    : '$_roomDailyRewardAmount Coins · مستقلة عن مكافأة الحساب',
                style: const TextStyle(color: Colors.white60, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed:
              _roomDailyRewardLoading ||
                  _roomDailyRewardClaiming ||
                  _roomDailyRewardClaimed ||
                  !_roomDailyRewardActive
              ? null
              : _claimRoomDailyReward,
          icon: _roomDailyRewardClaiming
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _roomDailyRewardClaimed
                      ? Icons.check_circle_outline
                      : Icons.redeem,
                  size: 17,
                ),
          label: Text(
            _roomDailyRewardLoading
                ? '...'
                : _roomDailyRewardClaimed
                ? 'تم الاستلام'
                : 'استلام',
          ),
        ),
      ],
    ),
  );

  Future<void> _loadBomb() async {
    try {
      await _client.rpc(
        'refresh_room_bomb',
        params: {'p_room_id': widget.roomId},
      );
      final bomb = await _client
          .from('room_bombs')
          .select('*')
          .eq('room_id', widget.roomId)
          .maybeSingle();
      final levels = await _client
          .from('room_bomb_levels')
          .select('level,threshold,reward_min,reward_max,active')
          .order('level');
      if (mounted)
        setState(() {
          _bomb = bomb;
          _bombLevels = levels.cast<Map<String, dynamic>>();
        });
    } catch (_) {
      // The bomb is an optional room feature. A missing/temporarily unavailable
      // bomb RPC must not block room entry or make a successful gift look failed.
      if (mounted)
        setState(() {
          _bomb = null;
          _bombLevels = [];
        });
    }
  }

  Future<void> _onSeatsChanged() async {
    await _loadSeats();
    await _refreshAudioPermissions();
  }

  Future<void> _loadSeats() async {
    final rows = await _client
        .from('room_seats')
        .select('seat_no,user_id,seated_at')
        .eq('room_id', widget.roomId)
        .order('seat_no');
    final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
    final profiles = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : await _client
              .from('profiles')
              .select('id,handle,display_name,avatar_url,vip_level,color')
              .inFilter('id', ids);
    final byId = {for (final p in profiles) p['id'].toString(): p};
    if (mounted)
      setState(
        () => _seats = rows
            .map((r) => {...r, 'member': byId[r['user_id'].toString()]})
            .toList(),
      );
  }

  Future<void> _loadRoomBackground() async {
    try {
      final row = await _client
          .from('room_backgrounds')
          .select('image_url')
          .eq('room_id', widget.roomId)
          .maybeSingle();
      if (mounted)
        setState(() => _roomBackgroundUrl = row?['image_url']?.toString());
    } catch (_) {
      // Keep the room usable when optional shared-background support is absent.
    }
  }

  Future<void> _openBackgroundPicker() async {
    if (_room?['owner_id'] != _userId) return;
    try {
      final items = await _client
          .from('shop_items')
          .select('id,name,price,duration_days,image_url,active')
          .eq('item_type', 'room_background')
          .eq('active', true)
          .order('price');
      final inventory = await _client
          .from('user_inventory')
          .select('item_id,expires_at')
          .eq('user_id', _userId!);
      final now = DateTime.now().toUtc();
      final owned = <String>{};
      for (final entry in inventory) {
        final expires = entry['expires_at'] == null
            ? null
            : DateTime.tryParse(entry['expires_at'].toString())?.toUtc();
        if (expires == null || expires.isAfter(now)) {
          owned.add(entry['item_id'].toString());
        }
      }
      if (!mounted) return;
      final eligible = items.cast<Map<String, dynamic>>();
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: HamsatApp.surface,
        builder: (sheetContext) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .65,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'خلفية الغرفة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: HamsatApp.gold,
                  ),
                  title: const Text('اختيار صورة من معرض الهاتف'),
                  subtitle: const Text('JPG أو PNG أو WEBP · حتى 5 ميغابايت'),
                  onTap: () => Navigator.pop(sheetContext, <String, dynamic>{
                    'gallery': true,
                  }),
                ),
                Expanded(
                  child: eligible.isEmpty
                      ? const Center(
                          child: Text(
                            'لا توجد خلفيات مجانية أو مملوكة لهذا الحساب.',
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: .95,
                              ),
                          itemCount: eligible.length,
                          itemBuilder: (context, index) {
                            final item = eligible[index];
                            final image = item['image_url']?.toString();
                            return InkWell(
                              onTap: () => Navigator.pop(sheetContext, item),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.black26,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: HamsatApp.gold.withValues(alpha: .3),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Expanded(
                                      child:
                                          image != null &&
                                              image.startsWith('http')
                                          ? ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.network(
                                                image,
                                                fit: BoxFit.cover,
                                                width: double.infinity,
                                                errorBuilder: (_, __, ___) =>
                                                    const Icon(
                                                      Icons.image_not_supported,
                                                      color: HamsatApp.gold,
                                                    ),
                                              ),
                                            )
                                          : const Icon(
                                              Icons.wallpaper,
                                              color: HamsatApp.gold,
                                              size: 42,
                                            ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item['name']?.toString() ?? 'خلفية',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      (item['price'] as num? ?? 0) == 0 ||
                                              owned.contains(
                                                item['id'].toString(),
                                              )
                                          ? 'متاحة للاستخدام'
                                          : 'شراء · ${item['price']} Coins',
                                      style: TextStyle(
                                        color:
                                            (item['price'] as num? ?? 0) == 0 ||
                                                owned.contains(
                                                  item['id'].toString(),
                                                )
                                            ? HamsatApp.teal
                                            : HamsatApp.gold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    <String, dynamic>{'reset': true},
                  ),
                  child: const Text('إزالة الخلفية الحالية'),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected == null) return;
      if (selected['gallery'] == true) {
        final picked = await ImagePicker().pickImage(
          source: ImageSource.gallery,
          imageQuality: 90,
          maxWidth: 2048,
        );
        if (picked == null) return;
        final extension = picked.name.split('.').last.toLowerCase();
        const mimeByExtension = <String, String>{
          'jpg': 'image/jpeg',
          'jpeg': 'image/jpeg',
          'png': 'image/png',
          'webp': 'image/webp',
        };
        final contentType = mimeByExtension[extension];
        if (contentType == null) {
          throw Exception('الصيغ المدعومة: JPG وPNG وWEBP.');
        }
        final bytes = await picked.readAsBytes();
        if (bytes.length > 5 * 1024 * 1024) {
          throw Exception('حجم الصورة يجب ألا يتجاوز 5 ميغابايت.');
        }
        if (!mounted) return;
        final confirmImage = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('معاينة خلفية الغرفة'),
            content: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                bytes,
                width: 320,
                height: 220,
                fit: BoxFit.cover,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('حفظ وتطبيق'),
              ),
            ],
          ),
        );
        if (confirmImage != true) return;
        final normalizedExtension = extension == 'jpeg' ? 'jpg' : extension;
        final path =
            '${_userId}/room-backgrounds/${DateTime.now().millisecondsSinceEpoch}-${math.Random.secure().nextInt(1 << 32)}.$normalizedExtension';
        final uploaded = await _client.storage
            .from('hamsat-media')
            .uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: contentType, upsert: false),
            );
        final imageUrl = _client.storage
            .from('hamsat-media')
            .getPublicUrl(uploaded);
        await _client.rpc(
          'save_room_background',
          params: {
            'p_room_id': widget.roomId,
            'p_image_url': imageUrl,
            'p_background_item_id': null,
          },
        );
        await _loadRoomBackground();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تم حفظ خلفية المعرض وتطبيقها على الغرفة.'),
            ),
          );
        }
        return;
      }
      final reset = selected['reset'] == true;
      if (!reset) {
        final price = (selected['price'] as num?)?.toInt() ?? 0;
        final isOwned = price == 0 || owned.contains(selected['id'].toString());
        if (!isOwned) {
          final confirmPurchase = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              title: const Text('شراء خلفية الغرفة'),
              content: Text('شراء هذه الخلفية مقابل $price Coins؟'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('شراء'),
                ),
              ],
            ),
          );
          if (confirmPurchase != true) return;
          await _client.rpc(
            'purchase_shop_item',
            params: {'p_item_id': selected['id']},
          );
        }
      }
      await _client.rpc(
        'save_room_background',
        params: {
          'p_room_id': widget.roomId,
          'p_image_url': reset ? null : selected['image_url'],
          'p_background_item_id': reset ? null : selected['id'],
        },
      );
      await _loadRoomBackground();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث خلفية الغرفة للجميع.')),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _loadPendingInvitations() async {
    final userId = _userId;
    if (userId == null) return;
    try {
      final rows = await _client
          .from('room_seat_invitations')
          .select('id,room_id,inviter_id,invitee_id,seat_no,expires_at')
          .eq('room_id', widget.roomId)
          .eq('invitee_id', userId)
          .eq('status', 'pending')
          .gt('expires_at', DateTime.now().toUtc().toIso8601String())
          .order('created_at', ascending: false)
          .limit(3);
      if (mounted)
        setState(() => _pendingInvitations = rows.cast<Map<String, dynamic>>());
    } catch (_) {
      // Older deployed schemas may not yet expose seat invitations.
    }
  }

  Future<void> _inviteMemberToSeat() async {
    if (_room?['owner_id'] != _userId) return;
    await _loadMembers();
    final candidates = _members.where((m) => m['user_id'] != _userId).toList();
    if (!mounted) return;
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يوجد أعضاء آخرون داخل الغرفة لدعوتهم.'),
        ),
      );
      return;
    }
    String targetId = candidates.first['user_id'].toString();
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: HamsatApp.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'دعوة عضو إلى المايك',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: targetId,
                  decoration: const InputDecoration(labelText: 'العضو'),
                  items: candidates.map((member) {
                    final profile =
                        member['profile'] as Map<String, dynamic>? ?? {};
                    return DropdownMenuItem(
                      value: member['user_id'].toString(),
                      child: Text(
                        profile['display_name']?.toString() ??
                            profile['handle']?.toString() ??
                            'عضو',
                      ),
                    );
                  }).toList(),
                  onChanged: (value) =>
                      setSheetState(() => targetId = value ?? targetId),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, targetId),
                    child: const Text('إرسال الدعوة'),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ستنتهي الدعوة تلقائيًا بعد 30 ثانية.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (selected == null) return;
    try {
      final result = await _client.rpc(
        'invite_room_member_to_seat',
        params: {'p_room_id': widget.roomId, 'p_target_user': selected},
      );
      if (!mounted) return;
      final seatNo = result is Map ? result['seat_no'] : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            seatNo == null
                ? 'تم إرسال دعوة المايك.'
                : 'تم إرسال الدعوة للمقعد $seatNo.',
          ),
        ),
      );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _respondToSeatInvitation(
    String invitationId,
    bool accept,
  ) async {
    try {
      await _client.rpc(
        'respond_room_seat_invitation',
        params: {'p_invitation_id': invitationId, 'p_accept': accept},
      );
      await _loadPendingInvitations();
      await _loadSeats();
      await _refreshAudioPermissions();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              accept ? 'تم قبول الدعوة والصعود إلى المايك.' : 'تم رفض الدعوة.',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _openSeatMemberActions(
    Map<String, dynamic> seat,
    Map<String, dynamic>? profile,
  ) async {
    if (!_canModerateRoom || seat['user_id'] == _userId) return;
    final targetId = seat['user_id'].toString();
    final displayName = profile?['display_name']?.toString() ?? 'العضو';
    var currentlyMuted = false;
    try {
      final muteRow = await _client
          .from('room_participant_mutes')
          .select('user_id')
          .eq('room_id', widget.roomId)
          .eq('user_id', targetId)
          .eq('muted', true)
          .maybeSingle();
      currentlyMuted = muteRow != null;
    } catch (_) {}
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: HamsatApp.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                displayName,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                seat['seat_no'] == null
                    ? 'عضو في الغرفة'
                    : 'المقعد ${seat['seat_no']}',
              ),
            ),
            if (_room?['owner_id'] == _userId && seat['seat_no'] != null)
              ListTile(
                leading: const Icon(Icons.mic_off_outlined),
                title: const Text('إنزال من المايك'),
                onTap: () => Navigator.pop(sheetContext, 'remove_seat'),
              ),
            ListTile(
              leading: Icon(
                currentlyMuted
                    ? Icons.volume_up_outlined
                    : Icons.volume_off_outlined,
              ),
              title: Text(
                currentlyMuted ? 'إلغاء كتم العضو' : 'كتم العضو في الغرفة',
              ),
              onTap: () => Navigator.pop(sheetContext, 'toggle_mute'),
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text(
                'طرد من الغرفة',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () => Navigator.pop(sheetContext, 'kick'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (action == null) return;
    try {
      if (action == 'remove_seat') {
        await _client.rpc(
          'host_remove_room_seat',
          params: {'p_room_id': widget.roomId, 'p_target_user': targetId},
        );
        await _refreshAudioPermissions();
      } else if (action == 'toggle_mute') {
        final nextMuted = !currentlyMuted;
        final response = await _client.functions.invoke(
          'livekit-moderate',
          body: {
            'room_id': widget.roomId,
            'participant_id': targetId,
            'muted': nextMuted,
          },
        );
        if (response.data is Map && response.data['error'] != null) {
          throw Exception(response.data['error'].toString());
        }
        if (nextMuted) {
          await _client.from('room_participant_mutes').upsert({
            'room_id': widget.roomId,
            'user_id': targetId,
            'muted': true,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }, onConflict: 'room_id,user_id');
        } else {
          await _client
              .from('room_participant_mutes')
              .delete()
              .eq('room_id', widget.roomId)
              .eq('user_id', targetId);
        }
      } else if (action == 'kick') {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('تأكيد الطرد'),
            content: Text(
              'سيتم إخراج $displayName من الغرفة وإنهاء اتصاله الصوتي.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('طرد'),
              ),
            ],
          ),
        );
        if (confirm != true) return;
        final response = await _client.functions.invoke(
          'livekit-kick',
          body: {'room_id': widget.roomId, 'participant_id': targetId},
        );
        if (response.data is Map && response.data['error'] != null) {
          throw Exception(response.data['error'].toString());
        }
      }
      await _loadSeats();
      await _loadMembers();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              action == 'kick'
                  ? 'تم طرد العضو.'
                  : action == 'toggle_mute'
                  ? (currentlyMuted ? 'تم إلغاء كتم العضو.' : 'تم كتم العضو.')
                  : 'تم إنزال العضو من المايك.',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _loadMembers() async {
    final rows = await _client
        .from('room_members')
        .select('user_id,joined_at')
        .eq('room_id', widget.roomId)
        .order('joined_at');
    final ids = rows.map((r) => r['user_id'].toString()).toList();
    final profiles = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : await _client
              .from('profiles')
              .select('id,display_name,handle,avatar_url')
              .inFilter('id', ids);
    final byId = {for (final p in profiles) p['id'].toString(): p};
    if (mounted)
      setState(
        () => _members = rows
            .map((r) => {...r, 'profile': byId[r['user_id'].toString()]})
            .toList(),
      );
  }

  String _requestUuid() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = Uint8List.fromList(
      bytes,
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _openRoomGiftSheet() async {
    if (_members.isEmpty) {
      await _loadMembers();
    }
    try {
      final gifts = await _client
          .from('gifts')
          .select('id,name,price,image_url,animation_url,category')
          .eq('active', true)
          .order('price');
      if (!mounted) return;
      final giftRecipientsById = <String, Map<String, dynamic>>{
        for (final member in _members)
          if (member['user_id'].toString() != _userId)
            member['user_id'].toString(): member,
      };
      for (final seat in _seats) {
        final id = seat['user_id'].toString();
        if (id != _userId && !giftRecipientsById.containsKey(id)) {
          giftRecipientsById[id] = {
            'user_id': id,
            'profile': seat['member'] as Map<String, dynamic>? ?? {},
          };
        }
      }
      final giftRecipients = giftRecipientsById.values.toList();
      if (giftRecipients.isEmpty || gifts.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لا توجد هدايا أو أعضاء آخرون متاحون داخل الغرفة.'),
          ),
        );
        return;
      }
      String recipientId = giftRecipients.first['user_id'].toString();
      String category = gifts.first['category']?.toString() ?? 'app';
      String giftId = gifts.first['id'].toString();
      int quantity = 1;
      bool sendToAllSeated = false;
      final selected = await showModalBottomSheet<Map<String, String>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: HamsatApp.surface,
        builder: (_) => StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              20,
              18,
              MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'إهداء داخل الغرفة',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in const [
                        ('app', 'هدايا ثابتة'),
                        ('lucky', 'هدايا الحظ'),
                        ('event', 'هدايا مخصصة'),
                        ('special', 'هدايا فخمة'),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: ChoiceChip(
                            label: Text(entry.$2),
                            selected: category == entry.$1,
                            onSelected: (_) {
                              final inCategory = entry.$1 == 'event'
                                  ? <Map<String, dynamic>>[]
                                  : gifts
                                        .where(
                                          (g) =>
                                              (g['category']?.toString() ??
                                                  'app') ==
                                              entry.$1,
                                        )
                                        .toList();
                              setSheetState(() {
                                category = entry.$1;
                                giftId = inCategory.isEmpty
                                    ? ''
                                    : inCategory.first['id'].toString();
                              });
                            },
                            selectedColor: HamsatApp.gold.withOpacity(0.18),
                            labelStyle: TextStyle(
                              color: category == entry.$1
                                  ? HamsatApp.gold
                                  : Colors.white70,
                              fontSize: 11,
                            ),
                            side: BorderSide(
                              color: category == entry.$1
                                  ? HamsatApp.gold
                                  : Colors.white12,
                            ),
                            showCheckmark: false,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إرسال إلى جميع الجالسين على المقاعد'),
                  value: sendToAllSeated,
                  onChanged: (value) =>
                      setSheetState(() => sendToAllSeated = value),
                ),
                if (!sendToAllSeated)
                  DropdownButtonFormField<String>(
                    initialValue: recipientId,
                    decoration: const InputDecoration(labelText: 'المستلم'),
                    items: giftRecipients.map((m) {
                      final profile =
                          m['profile'] as Map<String, dynamic>? ?? {};
                      return DropdownMenuItem(
                        value: m['user_id'].toString(),
                        child: Text(
                          profile['display_name']?.toString() ?? 'عضو',
                        ),
                      );
                    }).toList(),
                    onChanged: (v) =>
                        setSheetState(() => recipientId = v ?? recipientId),
                  ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: quantity,
                  decoration: const InputDecoration(
                    labelText: 'الكمية لكل مستلم',
                  ),
                  items: const [1, 10, 99]
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text('×$value'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => quantity = value ?? quantity),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final visible = gifts
                        .where(
                          (g) =>
                              (g['category']?.toString() ?? 'app') == category,
                        )
                        .toList();
                    if (category == 'event') {
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 22,
                        ),
                        decoration: BoxDecoration(
                          color: HamsatApp.background,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: HamsatApp.gold.withOpacity(.2),
                          ),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.auto_awesome,
                              color: HamsatApp.gold,
                              size: 30,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'هدايا مخصصة',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'سنضيف هنا هداياك الخاصة لاحقًا.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white60,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return visible.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'لا توجد هدايا في هذا التصنيف حاليًا.',
                              style: TextStyle(color: Colors.white60),
                            ),
                          )
                        : DropdownButtonFormField<String>(
                            initialValue:
                                visible.any((g) => g['id'].toString() == giftId)
                                ? giftId
                                : visible.first['id'].toString(),
                            decoration: const InputDecoration(
                              labelText: 'الهدية',
                            ),
                            items: visible
                                .map(
                                  (g) => DropdownMenuItem(
                                    value: g['id'].toString(),
                                    child: Text(
                                      '${g['name']} · ${g['price']} Coins',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) =>
                                setSheetState(() => giftId = v ?? giftId),
                          );
                  },
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final previewGift = gifts
                        .where((g) => g['id'].toString() == giftId)
                        .firstOrNull;
                    if (previewGift == null) return const SizedBox.shrink();
                    return Container(
                      height: 132,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: HamsatApp.background,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: HamsatApp.gold.withOpacity(.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 112,
                            child: _RoomGiftArtwork(
                              animationUrl: previewGift['animation_url']
                                  ?.toString(),
                              imageUrl: previewGift['image_url']?.toString(),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  previewGift['name']?.toString() ?? 'هدية',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '${previewGift['price'] ?? 0} Coins',
                                  style: const TextStyle(
                                    color: HamsatApp.gold,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'معاينة الهدية',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                if (const [
                  'luxury_spirit',
                  'luxury_queen',
                  'luxury_palace',
                  'luxury_cannon_gift',
                ].contains(giftId))
                  OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        await _client.rpc(
                          'preview_room_video_gift',
                          params: {
                            'p_room_id': widget.roomId,
                            'p_recipient': sendToAllSeated ? null : recipientId,
                            'p_gift_id': giftId,
                            'p_all_recipients': sendToAllSeated,
                          },
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'تم تشغيل معاينة الهدية دون خصم الرصيد.',
                              ),
                            ),
                          );
                        }
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(error.toString())),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.play_circle_outline),
                    label: const Text('تجربة الهدية دون خصم'),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: giftId.isEmpty
                      ? null
                      : () => Navigator.pop(context, {
                          'recipient': recipientId,
                          'gift': giftId,
                          'quantity': quantity.toString(),
                          'all': sendToAllSeated.toString(),
                        }),
                  child: const Text('متابعة'),
                ),
              ],
            ),
          ),
        ),
      );
      if (selected == null || !mounted) return;
      final gift = gifts.firstWhere(
        (g) => g['id'].toString() == selected['gift'],
      );
      final allRecipients = selected['all'] == 'true';
      final member = allRecipients
          ? null
          : giftRecipients.firstWhere(
              (m) => m['user_id'].toString() == selected['recipient'],
            );
      final profile = member?['profile'] as Map<String, dynamic>? ?? {};
      final recipientLabel = allRecipients
          ? 'جميع الجالسين على المقاعد'
          : (profile['display_name'] ?? 'عضو').toString();
      final unitPrice = (gift['price'] as num).toInt();
      final recipientCount = allRecipients
          ? (await _client
                    .from('room_seats')
                    .select('user_id')
                    .eq('room_id', widget.roomId))
                .map((row) => row['user_id'].toString())
                .where((id) => id != _userId)
                .toSet()
                .length
          : 1;
      if (recipientCount == 0) {
        throw Exception('لا يوجد أعضاء آخرون على مقاعد المايك.');
      }
      final estimatedTotal = unitPrice * quantity * recipientCount;
      final wallet = await _client
          .from('wallets')
          .select('balance')
          .eq('user_id', _userId!)
          .single();
      final currentBalance = (wallet['balance'] as num).toInt();
      if (currentBalance < estimatedTotal) {
        throw Exception(
          'رصيدك غير كافٍ. المطلوب $estimatedTotal Coins والمتاح $currentBalance Coins.',
        );
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('تأكيد إرسال الهدية'),
          content: Text(
            'إرسال ${gift['name']} ×$quantity إلى $recipientLabel'
            '${allRecipients ? ' ($recipientCount مستلمين)' : ''}'
            ' بإجمالي $estimatedTotal Coins؟',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('تأكيد'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      final requestId = _requestUuid();
      final result = allRecipients
          ? await _client.rpc(
              'send_room_gift_to_all',
              params: {
                'p_room_id': widget.roomId,
                'p_gift_id': selected['gift'],
                'p_quantity': quantity,
                'p_request_id': requestId,
              },
            )
          : await _client.rpc(
              'send_room_gift',
              params: {
                'p_room_id': widget.roomId,
                'p_recipient': selected['recipient'],
                'p_gift_id': selected['gift'],
                'p_quantity': quantity,
                'p_request_id': requestId,
              },
            );
      if (allRecipients && result is Map && result['recipients_count'] == 0) {
        throw Exception('لا يوجد أعضاء آخرون على مقاعد المايك.');
      }
      _startRoomGiftCannon();
      await _loadBomb();
      if (mounted)
        ScaffoldMessenger.of(this.context).showSnackBar(
          const SnackBar(content: Text('تم إرسال الهدية داخل الغرفة.')),
        );
    } catch (error) {
      _giftCannonTimer?.cancel();
      if (mounted) setState(() => _giftCannonVisible = false);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  void _startRoomGiftCannon() {
    _giftCannonTimer?.cancel();
    if (mounted) setState(() => _giftCannonVisible = true);
    _giftCannonTimer = Timer(const Duration(milliseconds: 2700), () {
      if (mounted) setState(() => _giftCannonVisible = false);
    });
  }

  Widget _buildRoomGiftCannon() {
    if (!_giftCannonVisible) return const SizedBox.shrink();
    return Positioned(
      bottom: 92,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: SizedBox(
          height: 150,
          child: const Center(child: _RoomGiftCannonAnimation()),
        ),
      ),
    );
  }

  Future<void> _loadRoomTicker() async {
    try {
      final event = await _client
          .from('room_activity_events')
          .select('event_type,payload')
          .eq('room_id', widget.roomId)
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      if (event == null || !mounted) return;
      final payload = event['payload'] is Map
          ? Map<String, dynamic>.from(event['payload'] as Map)
          : <String, dynamic>{};
      final message = switch (event['event_type']?.toString()) {
        'system' => payload['message']?.toString() ?? 'إعلان من إدارة الغرفة',
        'gift' => '${payload['gift_name'] ?? 'هدية'} أُرسلت داخل الغرفة',
        'game' => payload['message']?.toString() ?? 'بدأ نشاط جديد في الغرفة',
        'bomb' => '💣 انفجرت قنبلة الغرفة وتم توزيع الجوائز',
        'user_video_entrance' =>
          '✨ انضم ${payload['user_name'] ?? 'عضو'} إلى الغرفة',
        _ => 'مرحباً بك في غرفة همسات',
      };
      setState(() => _roomTickerText = message);
    } catch (_) {
      // Keep the welcome ticker when event history is unavailable.
    }
  }

  Future<void> _publishRoomAnnouncement() async {
    if (_room?['owner_id'] != _userId || _userId == null) return;
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إعلان الغرفة'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 160,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'اكتبي إعلانًا قصيرًا للأعضاء',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('نشر'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (message == null || message.isEmpty || !mounted) return;
    try {
      await _client.from('room_activity_events').insert({
        'room_id': widget.roomId,
        'actor_id': _userId,
        'event_type': 'system',
        'payload': {'message': message},
      });
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم نشر إعلان الغرفة.')));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Widget _buildRoomTicker() => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 2),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: HamsatApp.gold.withOpacity(.22)),
    ),
    child: Row(
      children: [
        const Icon(Icons.campaign_outlined, color: HamsatApp.gold, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRect(child: _RoomTickerMarquee(text: _roomTickerText)),
        ),
      ],
    ),
  );

  Future<void> _handleRoomActivity(Map<String, dynamic> event) async {
    final eventType = event['event_type']?.toString() ?? '';
    final payload = event['payload'] is Map
        ? Map<String, dynamic>.from(event['payload'] as Map)
        : <String, dynamic>{};
    if (mounted) {
      final message = switch (eventType) {
        'system' => payload['message']?.toString() ?? 'إعلان من إدارة الغرفة',
        'gift' => '${payload['gift_name'] ?? 'هدية'} وصلت إلى أحد أعضاء الغرفة',
        'game' => payload['message']?.toString() ?? 'بدأ نشاط جديد في الغرفة',
        'bomb' => '💣 انفجرت قنبلة الغرفة وتم توزيع الجوائز',
        'user_video_entrance' =>
          '✨ انضم ${payload['user_name'] ?? 'عضو'} إلى الغرفة',
        _ => null,
      };
      if (message != null) setState(() => _roomTickerText = message);
    }
    if (eventType == 'emoji') {
      final emojiId = payload['emoji']?.toString() ?? '';
      final actorId = event['actor_id']?.toString();
      if (!HamsatOriginalAssets.emojiIds.contains(emojiId) ||
          actorId == null ||
          actorId.isEmpty)
        return;
      try {
        final profile = await _client
            .from('profiles')
            .select('display_name,avatar_url')
            .eq('id', actorId)
            .maybeSingle();
        if (!mounted) return;
        final seat = _seats
            .where((item) => item['user_id']?.toString() == actorId)
            .firstOrNull;
        _roomEmojiOverlayTimer?.cancel();
        setState(() {
          _roomEmojiOverlay = {
            'emoji': emojiId,
            'name': profile?['display_name'] ?? 'عضو',
            'avatar': profile?['avatar_url'],
            'seat_no': seat?['seat_no'],
          };
        });
        _roomEmojiOverlayTimer = Timer(const Duration(milliseconds: 3400), () {
          if (mounted) setState(() => _roomEmojiOverlay = null);
        });
      } catch (_) {
        // A reaction animation is best-effort and must not affect room audio.
      }
      return;
    }
    if (eventType == 'bomb') {
      _bombCelebrationTimer?.cancel();
      if (mounted) setState(() => _bombCelebration = payload);
      _bombCelebrationTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) setState(() => _bombCelebration = null);
      });
      return;
    }
    if (eventType == 'game') {
      _gameActivityTimer?.cancel();
      if (mounted) setState(() => _gameActivity = payload);
      _gameActivityTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _gameActivity = null);
      });
      return;
    }
    if (eventType == 'user_video_entrance') {
      final videoUrl = payload['video_url']?.toString() ?? '';
      if (videoUrl.startsWith('https://')) {
        _roomEffectQueue.add({...payload, '_effect_type': 'entrance'});
        _showNextRoomEffect();
      }
      return;
    }
    if (eventType != 'gift') return;
    final giftId = payload['gift_id']?.toString();
    final actorId = event['actor_id']?.toString();
    final targetId = event['target_user_id']?.toString();
    if (giftId == null || giftId.isEmpty || actorId == null) return;
    try {
      final results = await Future.wait<dynamic>([
        _client
            .from('gifts')
            .select('id,name,image_url,animation_url,category')
            .eq('id', giftId)
            .maybeSingle()
            .then((value) => value),
        _client
            .from('profiles')
            .select('id,display_name,avatar_url')
            .inFilter('id', [actorId, if (targetId != null) targetId])
            .then((value) => value),
      ]);
      final gift = results[0] as Map<String, dynamic>?;
      final profiles = (results[1] as List).cast<Map<String, dynamic>>();
      final byId = {
        for (final profile in profiles) profile['id'].toString(): profile,
      };
      if (!mounted) return;
      _roomEffectQueue.add({
        ...payload,
        'gift_name': payload['gift_name'] ?? gift?['name'] ?? 'هدية',
        'image_url': gift?['image_url'],
        'animation_url': gift?['animation_url'],
        'category': payload['category'] ?? gift?['category'],
        'sender_name': byId[actorId]?['display_name'] ?? 'عضو',
        'sender_avatar': byId[actorId]?['avatar_url'],
        'recipient_name': targetId == null
            ? 'كل الغرفة'
            : byId[targetId]?['display_name'] ?? 'عضو',
        'preview_only': payload['preview_only'] == true,
        '_effect_type': 'gift',
      });
      _showNextRoomEffect();
    } catch (_) {
      // This visual layer must never interrupt room audio or gift sending.
    }
  }

  void _showNextRoomEffect() {
    if (!mounted ||
        _roomGiftOverlay != null ||
        _roomEntranceOverlay != null ||
        _roomEffectQueue.isEmpty)
      return;
    final next = _roomEffectQueue.removeAt(0);
    final isEntrance = next['_effect_type'] == 'entrance';
    setState(() {
      _roomGiftOverlay = isEntrance ? null : next;
      _roomEntranceOverlay = isEntrance ? next : null;
    });
    _giftOverlayTimer?.cancel();
    _giftOverlayTimer = Timer(
      Duration(
        seconds: isEntrance ? 8 : (next['preview_only'] == true ? 8 : 7),
      ),
      _dismissCurrentRoomEffect,
    );
  }

  void _dismissCurrentRoomEffect() {
    _giftOverlayTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _roomGiftOverlay = null;
      _roomEntranceOverlay = null;
    });
    _showNextRoomEffect();
  }

  Widget _buildRoomGiftOverlay() {
    final gift = _roomGiftOverlay;
    if (gift == null) return const SizedBox.shrink();
    final senderAvatar = gift['sender_avatar']?.toString();
    final multiplier = (gift['win_multiplier'] as num?)?.toInt() ?? 0;
    final winAmount = (gift['win_amount'] as num?)?.toInt() ?? 0;
    return Positioned.fill(
      child: Material(
        color: Colors.black.withOpacity(.88),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 430),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF302313), Color(0xFF15120D)],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: HamsatApp.gold, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black87,
                        blurRadius: 28,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundImage:
                                senderAvatar != null &&
                                    senderAvatar.startsWith('http')
                                ? NetworkImage(senderAvatar)
                                : null,
                            child: senderAvatar == null
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${gift['sender_name']} أرسل هدية',
                              style: const TextStyle(
                                color: HamsatApp.gold,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'إغلاق التأثير',
                            onPressed: _dismissCurrentRoomEffect,
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TweenAnimationBuilder<double>(
                        tween: Tween(begin: .12, end: 1),
                        duration: const Duration(milliseconds: 760),
                        curve: Curves.easeOutBack,
                        builder: (context, progress, child) => SizedBox(
                          height: 230,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _GiftSparklePainter(progress),
                            child: Center(
                              child: Transform.scale(
                                scale: .72 + progress * .28,
                                child: child,
                              ),
                            ),
                          ),
                        ),
                        child: _RoomGiftArtwork(
                          animationUrl: gift['animation_url']?.toString(),
                          imageUrl: gift['image_url']?.toString(),
                          showAudioToggle: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        gift['gift_name']?.toString() ?? 'هدية',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'إلى ${gift['recipient_name']} · ×${gift['quantity'] ?? 1}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      if (gift['preview_only'] == true)
                        const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: Text(
                            'معاينة مجانية',
                            style: TextStyle(color: HamsatApp.teal),
                          ),
                        )
                      else if (multiplier > 0 && winAmount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'فوز ×$multiplier · +$winAmount Coins',
                            style: const TextStyle(
                              color: HamsatApp.gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      if (_roomEffectQueue.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(
                            'بعدها ${_roomEffectQueue.length} تأثير في الانتظار',
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoomEntranceOverlay() {
    final entrance = _roomEntranceOverlay;
    if (entrance == null) return const SizedBox.shrink();
    final videoUrl = entrance['video_url']?.toString();
    final avatar = entrance['user_avatar']?.toString();
    return Positioned.fill(
      child: Material(
        color: Colors.black.withOpacity(.84),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: HamsatApp.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: HamsatApp.gold, width: 1.4),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundImage:
                                avatar != null && avatar.startsWith('http')
                                ? NetworkImage(avatar)
                                : null,
                            child: avatar == null || avatar.isEmpty
                                ? const Icon(Icons.person)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              '${entrance['user_name'] ?? 'عضو'} دخل الغرفة',
                              style: const TextStyle(
                                color: HamsatApp.gold,
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _dismissCurrentRoomEffect,
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 300,
                        width: double.infinity,
                        child: _RoomGiftArtwork(
                          animationUrl: videoUrl,
                          imageUrl: avatar,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        entrance['entrance_name']?.toString() ?? 'دخولية مميزة',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGameActivityOverlay() {
    final activity = _gameActivity;
    if (activity == null) return const SizedBox.shrink();
    final message =
        activity['message']?.toString() ?? 'بدأ نشاط جديد في الغرفة';
    return Positioned(
      top: 24,
      left: 20,
      right: 20,
      child: IgnorePointer(
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: HamsatApp.surface.withOpacity(.98),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: HamsatApp.teal, width: 1.3),
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 20),
              ],
            ),
            child: Row(
              children: [
                const Icon(Icons.emoji_events, color: HamsatApp.gold, size: 34),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBombCelebration() {
    final bomb = _bombCelebration;
    if (bomb == null) return const SizedBox.shrink();
    final level = (bomb['level_completed'] as num?)?.toInt() ?? 1;
    return Positioned.fill(
      child: IgnorePointer(
        child: Container(
          color: Colors.black.withOpacity(.68),
          alignment: Alignment.center,
          child: Container(
            margin: const EdgeInsets.all(28),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
            decoration: BoxDecoration(
              color: const Color(0xFF21170D),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: HamsatApp.gold, width: 2),
              boxShadow: const [
                BoxShadow(
                  color: Colors.orangeAccent,
                  blurRadius: 32,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .05, end: 1),
                  duration: const Duration(milliseconds: 850),
                  curve: Curves.easeOutBack,
                  builder: (context, progress, child) => SizedBox(
                    width: 220,
                    height: 170,
                    child: CustomPaint(
                      painter: _BombBurstPainter(progress),
                      child: Center(
                        child: Transform.scale(
                          scale: .55 + progress * .55,
                          child: Transform.rotate(
                            angle: (1 - progress) * -.28,
                            child: const Icon(
                              Icons.local_fire_department,
                              color: Colors.orangeAccent,
                              size: 96,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '💥 انفجار القنبلة · LV$level',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: HamsatApp.gold,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'اكتمل المستوى وتم توزيع الجوائز على أعضاء الغرفة',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _loadMessages() async {
    final results = await Future.wait<dynamic>([
      _client
          .from('room_messages')
          .select('id,user_id,body,created_at')
          .eq('room_id', widget.roomId)
          .order('created_at')
          .limit(100),
      _client
          .from('room_activity_events')
          .select('id,actor_id,target_user_id,event_type,payload,created_at')
          .eq('room_id', widget.roomId)
          .order('created_at')
          .limit(100),
    ]);
    final messageRows = (results[0] as List).cast<Map<String, dynamic>>();
    final eventRows = (results[1] as List).cast<Map<String, dynamic>>();
    final profileIds = <String>{
      ...messageRows.map((row) => row['user_id'].toString()),
      ...eventRows.map((row) => row['actor_id'].toString()),
      ...eventRows
          .where((row) => row['target_user_id'] != null)
          .map((row) => row['target_user_id'].toString()),
    }.toList();
    final profiles = profileIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await _client
              .from('profiles')
              .select('id,display_name,color,avatar_url')
              .inFilter('id', profileIds);
    final byId = {for (final p in profiles) p['id'].toString(): p};
    if (!mounted) return;
    setState(() {
      _messages = messageRows.map((row) {
        final profile = byId[row['user_id'].toString()] ?? {};
        return {
          ...row,
          'display_name': profile['display_name'] ?? 'عضو',
          'color': profile['color'] ?? '#6B4B2E',
          'avatar_url': profile['avatar_url'],
        };
      }).toList();
      _roomActivities = eventRows.map((row) {
        final actor = byId[row['actor_id'].toString()] ?? {};
        final targetId = row['target_user_id']?.toString();
        final target = targetId == null ? null : byId[targetId];
        final rawPayload = row['payload'];
        return {
          ...row,
          'actor_name': actor['display_name'] ?? 'عضو',
          'target_name': target?['display_name'] ?? 'عضو',
          'payload': rawPayload is Map
              ? Map<String, dynamic>.from(rawPayload)
              : <String, dynamic>{},
        };
      }).toList();
    });
  }

  List<Map<String, dynamic>> get _roomTimelineItems {
    final items = <Map<String, dynamic>>[];
    if (_roomTab == 'all' || _roomTab == 'chat') {
      items.addAll(_messages.map((message) => {'kind': 'message', ...message}));
    }
    if (_roomTab != 'chat') {
      for (final event in _roomActivities) {
        final type = event['event_type']?.toString() ?? '';
        final include = switch (_roomTab) {
          'gifts' => type == 'gift',
          'games' => type == 'game' || type == 'bomb',
          _ => true,
        };
        if (include) items.add({'kind': 'event', ...event});
      }
    }
    items.sort((a, b) {
      final left =
          DateTime.tryParse(a['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final right =
          DateTime.tryParse(b['created_at']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return left.compareTo(right);
    });
    return items;
  }

  Widget _buildRoomTimelineItem(Map<String, dynamic> item) {
    if (item['kind'] == 'message') {
      final body = item['body']?.toString() ?? '';
      final isOriginalEmoji = HamsatOriginalAssets.emojiIds.contains(body);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 15,
              backgroundImage:
                  (item['avatar_url']?.toString().startsWith('http') ?? false)
                  ? NetworkImage(item['avatar_url'].toString())
                  : null,
              child: item['avatar_url'] == null
                  ? const Icon(Icons.person, size: 16)
                  : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['display_name']?.toString() ?? 'عضو',
                    style: const TextStyle(
                      color: HamsatApp.gold,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  if (isOriginalEmoji)
                    HamsatOriginalAssetImage(
                      path: HamsatOriginalAssets.emojiPath(body),
                      width: 52,
                      height: 52,
                    )
                  else
                    Text(body, style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final type = item['event_type']?.toString() ?? '';
    final payload = item['payload'] is Map
        ? Map<String, dynamic>.from(item['payload'] as Map)
        : <String, dynamic>{};
    final emojiId = payload['emoji']?.toString() ?? '';
    final isEmoji =
        type == 'emoji' && HamsatOriginalAssets.emojiIds.contains(emojiId);
    final icon = switch (type) {
      'gift' => Icons.card_giftcard,
      'game' => Icons.sports_esports,
      'bomb' => Icons.warning_amber_rounded,
      'emoji' => Icons.emoji_emotions_outlined,
      'user_video_entrance' => Icons.celebration_outlined,
      _ => Icons.campaign_outlined,
    };
    final description = switch (type) {
      'gift' =>
        '${item['actor_name']} أرسل هدية إلى ${item['target_name']} · ${payload['gift_name'] ?? 'هدية'} ×${payload['quantity'] ?? 1}',
      'game' => payload['message']?.toString() ?? 'نشاط لعبة في الغرفة',
      'bomb' => 'انفجرت قنبلة الغرفة وتم توزيع الجوائز',
      'emoji' => '${item['actor_name']} أرسل تفاعلاً',
      'user_video_entrance' =>
        '${payload['user_name'] ?? item['actor_name']} دخل الغرفة',
      'system' => payload['message']?.toString() ?? 'إعلان من إدارة الغرفة',
      _ => 'نشاط في الغرفة',
    };
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: HamsatApp.surface.withOpacity(.72),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          if (isEmoji)
            HamsatOriginalAssetImage(
              path: HamsatOriginalAssets.emojiPath(emojiId),
              width: 42,
              height: 42,
            )
          else
            Icon(icon, color: HamsatApp.gold, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              description,
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _takeSeat(int seatNo) async {
    try {
      await _client.rpc(
        'request_room_seat',
        params: {'p_room_id': widget.roomId, 'p_seat_no': seatNo},
      );
      await _loadSeats();
      await _refreshAudioPermissions();
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم حجز المقعد.')));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _leaveSeat() async {
    try {
      await _client.rpc(
        'leave_room_seat',
        params: {'p_room_id': widget.roomId},
      );
      await _loadSeats();
      // Refresh the LiveKit token immediately so a former seat holder loses
      // publish permission without waiting for the next realtime event.
      await _refreshAudioPermissions();
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تمت مغادرة المقعد.')));
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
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
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendRoomEmoji(String emojiId) async {
    if (_sending || !HamsatOriginalAssets.emojiIds.contains(emojiId)) return;
    setState(() => _sending = true);
    try {
      await _client.rpc(
        'send_room_emoji',
        params: {'p_room_id': widget.roomId, 'p_emoji': emojiId},
      );
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إرسال التفاعل')));
      }
    } catch (error) {
      // Match the official web behavior: listeners who are not on a mic seat
      // can still share the original emoji artwork in room chat.
      if (error.toString().contains('مقاعد المايك')) {
        try {
          await _client.from('room_messages').insert({
            'room_id': widget.roomId,
            'user_id': _userId,
            'body': emojiId,
          });
          await _loadMessages();
        } catch (fallbackError) {
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(fallbackError.toString())));
          }
        }
      } else if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _openRoomEmojiPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatApp.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white30,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: 14),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'تفاعلات همسات',
                  style: TextStyle(
                    color: HamsatApp.gold,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                itemCount: HamsatOriginalAssets.emojiIds.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                ),
                itemBuilder: (context, index) {
                  final id = HamsatOriginalAssets.emojiIds[index];
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      _sendRoomEmoji(id);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: HamsatApp.gold.withValues(alpha: .18),
                        ),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: HamsatOriginalAssetImage(
                        path: HamsatOriginalAssets.emojiPath(id),
                        fit: BoxFit.contain,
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
  }

  Widget _roomActionTab(String label, String value, VoidCallback onTap) {
    final selected = _roomTab == value;
    return Expanded(
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: HamsatApp.gold.withOpacity(0.18),
        labelStyle: TextStyle(
          color: selected ? HamsatApp.gold : Colors.white70,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          fontSize: 12,
        ),
        side: BorderSide(color: selected ? HamsatApp.gold : Colors.white12),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 2),
      ),
    );
  }

  Widget _buildSeatCard(int seatNo, {double width = 112, double height = 62}) {
    final occupied = _seats
        .where((seat) => (seat['seat_no'] as num).toInt() == seatNo)
        .firstOrNull;
    final member = occupied?['member'] as Map<String, dynamic>?;
    final mine = occupied?['user_id'] == _userId;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          InkWell(
            onTap:
                occupied == null &&
                    (seatNo != 1 || _room?['owner_id'] == _userId)
                ? () => _takeSeat(seatNo)
                : occupied != null && _canModerateRoom && !mine
                ? () => _openSeatMemberActions(occupied, member)
                : null,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              decoration: BoxDecoration(
                color: HamsatApp.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: mine ? HamsatApp.gold : Colors.white12,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (member?['avatar_url']?.toString().startsWith('http') ==
                      true)
                    CircleAvatar(
                      radius: height > 70 ? 20 : 16,
                      backgroundImage: NetworkImage(
                        member!['avatar_url'].toString(),
                      ),
                    )
                  else
                    Icon(
                      occupied == null
                          ? Icons.add_circle_outline
                          : Icons.person,
                      color: occupied == null ? HamsatApp.teal : HamsatApp.gold,
                      size: height > 70 ? 26 : 22,
                    ),
                  const SizedBox(height: 4),
                  Text(
                    member?['display_name']?.toString() ??
                        (seatNo == 1 ? 'مقعد المضيفة' : 'مقعد $seatNo'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: height > 70 ? 12 : 11),
                  ),
                ],
              ),
            ),
          ),
          if ((_roomEmojiOverlay?['seat_no'] as num?)?.toInt() == seatNo)
            Positioned(
              top: -14,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 3400),
                    curve: Curves.easeOut,
                    builder: (context, progress, child) => Opacity(
                      opacity: (1 - progress).clamp(0, 1),
                      child: Transform.translate(
                        offset: Offset(0, -55 * progress),
                        child: Transform.scale(
                          scale: .55 + (.45 * progress),
                          child: child,
                        ),
                      ),
                    ),
                    child: HamsatOriginalAssetImage(
                      path: HamsatOriginalAssets.emojiPath(
                        _roomEmojiOverlay!['emoji'].toString(),
                      ),
                      width: 64,
                      height: 64,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _giftOverlayTimer?.cancel();
    _roomEmojiOverlayTimer?.cancel();
    _giftCannonTimer?.cancel();
    _bombCelebrationTimer?.cancel();
    _gameActivityTimer?.cancel();
    _roomEffectQueue.clear();
    RoomMiniController.hide();
    _messageController.dispose();
    _scrollController.dispose();
    final channel = _channel;
    if (channel != null) _client.removeChannel(channel);
    _audio.disconnect();
    _client
        .rpc('leave_room_presence', params: {'p_room_id': widget.roomId})
        .ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final seatLayout = room?['seat_layout']?.toString() ?? 'grid';
    return Scaffold(
      appBar: AppBar(
        title: Text(
          room?['title']?.toString() ?? widget.roomTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: 'تصغير الغرفة مع استمرار الصوت',
            onPressed: _minimizeRoom,
            icon: const Icon(Icons.picture_in_picture_alt_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'خيارات الغرفة',
            onSelected: (value) {
              switch (value) {
                case 'copy':
                  _copyRoomId();
                  break;
                case 'background':
                  _openBackgroundPicker();
                  break;
                case 'settings':
                  _editRoomSettings();
                  break;
                case 'announcement':
                  _publishRoomAnnouncement();
                  break;
                case 'gift':
                  _openRoomGiftSheet();
                  break;
                case 'games':
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RoomGamesScreen(
                        roomId: widget.roomId,
                        isHost: _room?['owner_id'] == _userId,
                      ),
                    ),
                  );
                  break;
                case 'refresh':
                  _loadRoomContent();
                  break;
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'copy',
                child: ListTile(
                  leading: Icon(Icons.copy_outlined),
                  title: Text('نسخ رقم الغرفة'),
                ),
              ),
              if (_room?['owner_id'] == _userId)
                const PopupMenuItem(
                  value: 'background',
                  child: ListTile(
                    leading: Icon(Icons.wallpaper_outlined),
                    title: Text('خلفية الغرفة'),
                  ),
                ),
              if (_room?['owner_id'] == _userId)
                const PopupMenuItem(
                  value: 'settings',
                  child: ListTile(
                    leading: Icon(Icons.settings_outlined),
                    title: Text('إعدادات الغرفة'),
                  ),
                ),
              if (_room?['owner_id'] == _userId)
                const PopupMenuItem(
                  value: 'announcement',
                  child: ListTile(
                    leading: Icon(Icons.campaign_outlined),
                    title: Text('إعلان الغرفة'),
                  ),
                ),
              const PopupMenuItem(
                value: 'gift',
                child: ListTile(
                  leading: Icon(Icons.card_giftcard),
                  title: Text('إهداء داخل الغرفة'),
                ),
              ),
              const PopupMenuItem(
                value: 'games',
                child: ListTile(
                  leading: Icon(Icons.sports_esports_outlined),
                  title: Text('ألعاب الغرفة'),
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh),
                  title: Text('تحديث'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            )
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.orangeAccent,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    const Text('تعذّر دخول الغرفة'),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          _loading = true;
                          _error = null;
                        });
                        _enterRoom();
                      },
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
            )
          : Stack(
              children: [
                Column(
                  children: [
                    _RoomInfo(
                      room: room ?? {},
                      seats: _seats.length,
                      backgroundUrl: _roomBackgroundUrl,
                    ),
                    _buildRoomTicker(),
                    if (_roomDailyRewardActive) _buildRoomDailyRewardCard(),
                    if (_pendingInvitations.isNotEmpty)
                      _SeatInvitationCard(
                        invitation: _pendingInvitations.first,
                        onAccept: () => _respondToSeatInvitation(
                          _pendingInvitations.first['id'].toString(),
                          true,
                        ),
                        onDecline: () => _respondToSeatInvitation(
                          _pendingInvitations.first['id'].toString(),
                          false,
                        ),
                      ),
                    if (_bomb != null)
                      _RoomBombCard(bomb: _bomb!, levels: _bombLevels),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _audioError ??
                                  (_audioLoading
                                      ? 'جارٍ الاتصال بالصوت...'
                                      : (_audioConnected
                                            ? 'الصوت المباشر متصل'
                                            : 'الصوت غير متصل')),
                              style: TextStyle(
                                color: _audioConnected
                                    ? HamsatApp.teal
                                    : Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          if (_audioConnected)
                            IconButton.filledTonal(
                              onPressed: _toggleRoomAudio,
                              icon: Icon(
                                _roomAudioMuted
                                    ? Icons.volume_off
                                    : Icons.volume_up,
                              ),
                              tooltip: _roomAudioMuted
                                  ? 'تشغيل صوت الأعضاء على جهازي'
                                  : 'كتم صوت الأعضاء على جهازي',
                            ),
                          if (_audioConnected && _canPublish)
                            IconButton.filledTonal(
                              onPressed: _toggleMic,
                              icon: Icon(_micMuted ? Icons.mic_off : Icons.mic),
                              tooltip: _micMuted
                                  ? 'تشغيل المايك'
                                  : 'كتم المايك',
                            )
                          else if (!_audioConnected)
                            IconButton(
                              onPressed: _audioLoading ? null : _connectAudio,
                              icon: const Icon(Icons.refresh),
                              tooltip: 'إعادة الاتصال بالصوت',
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'مقاعد الغرفة',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 17,
                              ),
                            ),
                          ),
                          if (room?['owner_id'] == _userId)
                            IconButton(
                              tooltip: 'دعوة عضو للمايك',
                              onPressed: _inviteMemberToSeat,
                              icon: const Icon(
                                Icons.person_add_alt_1,
                                color: HamsatApp.gold,
                              ),
                            ),
                          TextButton(
                            onPressed: _leaveSeat,
                            child: const Text('مغادرة المقعد'),
                          ),
                        ],
                      ),
                    ),
                    Builder(
                      builder: (context) {
                        final seatLimit =
                            ((room?['seat_limit'] as num?)?.toInt() ?? 12)
                                .clamp(1, 15);
                        final configuredTopCount = seatLayout == 'one-top'
                            ? 1
                            : seatLayout == 'two-top'
                            ? 2
                            : 0;
                        final topCount = configuredTopCount
                            .clamp(0, seatLimit)
                            .toInt();
                        if (topCount > 0) {
                          final remaining = List<int>.generate(
                            (seatLimit - topCount).clamp(0, seatLimit).toInt(),
                            (index) => index + topCount + 1,
                          );
                          return Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  topCount,
                                  (index) => Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                    ),
                                    child: _buildSeatCard(
                                      index + 1,
                                      width: 132,
                                      height: 88,
                                    ),
                                  ),
                                ),
                              ),
                              if (remaining.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 116,
                                  child: GridView.builder(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    scrollDirection: Axis.horizontal,
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                          crossAxisCount: 2,
                                          mainAxisSpacing: 8,
                                          crossAxisSpacing: 8,
                                          childAspectRatio: 1.12,
                                        ),
                                    itemCount: remaining.length,
                                    itemBuilder: (context, index) =>
                                        _buildSeatCard(remaining[index]),
                                  ),
                                ),
                              ],
                            ],
                          );
                        }
                        return SizedBox(
                          height: 146,
                          child: GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            scrollDirection: Axis.horizontal,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: seatLayout == 'row' ? 1 : 2,
                                  mainAxisSpacing: 8,
                                  crossAxisSpacing: 8,
                                  childAspectRatio: seatLayout == 'row'
                                      ? 2.4
                                      : 1.35,
                                ),
                            itemCount: seatLimit,
                            itemBuilder: (context, index) =>
                                _buildSeatCard(index + 1),
                          ),
                        );
                      },
                    ),
                    if (_members.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(
                            'أعضاء الغرفة (${_members.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          children: _members.map((member) {
                            final profile =
                                member['profile'] as Map<String, dynamic>? ??
                                {};
                            final memberId = member['user_id'].toString();
                            final seat = _seats
                                .where(
                                  (item) =>
                                      item['user_id'].toString() == memberId,
                                )
                                .firstOrNull;
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                radius: 17,
                                backgroundImage:
                                    (profile['avatar_url']
                                            ?.toString()
                                            .startsWith('http') ??
                                        false)
                                    ? NetworkImage(
                                        profile['avatar_url'].toString(),
                                      )
                                    : null,
                                child: profile['avatar_url'] == null
                                    ? const Icon(Icons.person, size: 18)
                                    : null,
                              ),
                              title: Text(
                                profile['display_name']?.toString() ?? 'عضو',
                              ),
                              subtitle: Text(
                                seat == null
                                    ? 'مستمع'
                                    : 'على المايك · مقعد ${seat['seat_no']}',
                              ),
                              trailing: _canModerateRoom && memberId != _userId
                                  ? IconButton(
                                      icon: const Icon(Icons.more_horiz),
                                      onPressed: () => _openSeatMemberActions(
                                        seat ?? {'user_id': memberId},
                                        profile,
                                      ),
                                    )
                                  : null,
                            );
                          }).toList(),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 2, 12, 4),
                      child: Row(
                        children: [
                          _roomActionTab(
                            'الكل',
                            'all',
                            () => setState(() => _roomTab = 'all'),
                          ),
                          const SizedBox(width: 8),
                          _roomActionTab(
                            'الدردشة',
                            'chat',
                            () => setState(() => _roomTab = 'chat'),
                          ),
                          const SizedBox(width: 8),
                          _roomActionTab('الهدايا', 'gifts', () {
                            setState(() => _roomTab = 'gifts');
                            _openRoomGiftSheet().whenComplete(() {
                              if (mounted) setState(() => _roomTab = 'all');
                            });
                          }),
                          const SizedBox(width: 8),
                          _roomActionTab('الألعاب', 'games', () {
                            setState(() => _roomTab = 'games');
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomGamesScreen(
                                  roomId: widget.roomId,
                                  isHost: _room?['owner_id'] == _userId,
                                ),
                              ),
                            ).then((_) {
                              if (mounted) setState(() => _roomTab = 'all');
                            });
                          }),
                        ],
                      ),
                    ),
                    const Divider(height: 20),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          'دردشة الغرفة',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _roomTimelineItems.isEmpty
                          ? Center(
                              child: Text(
                                'لا توجد عناصر في هذا التصنيف بعد',
                                style: TextStyle(color: Colors.white54),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.all(12),
                              itemCount: _roomTimelineItems.length,
                              itemBuilder: (context, index) =>
                                  _buildRoomTimelineItem(
                                    _roomTimelineItems[index],
                                  ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: ['😀', '❤️', '🔥', '👏', '🎉', '😂']
                            .map(
                              (emoji) => IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'إضافة $emoji للدردشة',
                                onPressed: () {
                                  final controller = _messageController;
                                  final selection = controller.selection;
                                  final text = controller.text;
                                  final start = selection.isValid
                                      ? selection.start
                                      : text.length;
                                  final end = selection.isValid
                                      ? selection.end
                                      : text.length;
                                  controller.value = controller.value.copyWith(
                                    text: text.replaceRange(start, end, emoji),
                                    selection: TextSelection.collapsed(
                                      offset: start + emoji.length,
                                    ),
                                    composing: TextRange.empty,
                                  );
                                },
                                icon: Text(
                                  emoji,
                                  style: const TextStyle(fontSize: 21),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),
                    SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
                        child: Row(
                          children: [
                            IconButton(
                              tooltip: 'تفاعلات همسات',
                              onPressed: _sending ? null : _openRoomEmojiPicker,
                              icon: const Icon(
                                Icons.emoji_emotions_outlined,
                                color: HamsatApp.gold,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                maxLength: 1000,
                                decoration: const InputDecoration(
                                  counterText: '',
                                  hintText: 'اكتبي رسالة للغرفة',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: _sending ? null : _sendMessage,
                              icon: const Icon(Icons.send),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      color: HamsatApp.surface,
                      child: Text(
                        _audioConnected
                            ? (_canPublish
                                  ? (_micMuted
                                        ? 'أنتِ متصلة كمستمعة. شغّلي المايك عند الحاجة.'
                                        : 'المايك يعمل')
                                  : 'أنتِ تستمعين. احجزي مقعدًا لتفعيل المايك.')
                            : 'تعذّر بدء الصوت المباشر. تحققي من الاتصال ثم أعيدي المحاولة.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
                _buildRoomGiftOverlay(),
                _buildRoomEntranceOverlay(),
                _buildBombCelebration(),
                _buildGameActivityOverlay(),
                _buildRoomGiftCannon(),
              ],
            ),
    );
  }
}

class _RoomInfo extends StatelessWidget {
  const _RoomInfo({
    required this.room,
    required this.seats,
    this.backgroundUrl,
  });
  final Map<String, dynamic> room;
  final int seats;
  final String? backgroundUrl;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      image: backgroundUrl != null && backgroundUrl!.startsWith('http')
          ? DecorationImage(
              image: NetworkImage(backgroundUrl!),
              fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: .58),
                BlendMode.darken,
              ),
            )
          : null,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          room['title']?.toString() ?? 'غرفة همسات',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          '${room['topic'] ?? 'عام'} · ROOM-${(room['public_id'] ?? '').toString().padLeft(6, '0')} · $seats مقعد مشغول',
          style: const TextStyle(color: Colors.white60, fontSize: 12),
        ),
        if ((room['description'] ?? '').toString().isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            room['description'].toString(),
            style: const TextStyle(color: Colors.white70),
          ),
        ],
      ],
    ),
  );
}

class _RoomBombCard extends StatelessWidget {
  const _RoomBombCard({required this.bomb, required this.levels});
  final Map<String, dynamic> bomb;
  final List<Map<String, dynamic>> levels;
  @override
  Widget build(BuildContext context) {
    final level = (bomb['level'] as num?)?.toInt() ?? 1;
    final progress = (bomb['progress'] as num?)?.toDouble() ?? 0;
    final config = levels
        .where((x) => (x['level'] as num?)?.toInt() == level)
        .firstOrNull;
    final threshold = (config?['threshold'] as num?)?.toDouble() ?? 1;
    final fraction = (progress / threshold).clamp(0.0, 1.0).toDouble();
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: HamsatApp.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HamsatApp.gold.withValues(alpha: .25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.bolt, color: HamsatApp.gold),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'قنبلة الغرفة · LV$level',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Text(
                '${progress.toInt()} / ${threshold.toInt()}',
                style: const TextStyle(color: HamsatApp.gold, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: fraction,
              minHeight: 8,
              backgroundColor: Colors.white12,
              color: HamsatApp.gold,
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: List.generate(5, (index) {
              final step = index + 1;
              final reached = step < level;
              final current = step == level;
              final color = reached
                  ? HamsatApp.teal
                  : current
                  ? HamsatApp.gold
                  : Colors.white24;
              return Expanded(
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: index == 4 ? 0 : 5),
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LV$step',
                        style: TextStyle(
                          fontSize: 9,
                          color: current
                              ? HamsatApp.gold
                              : reached
                              ? HamsatApp.teal
                              : Colors.white38,
                          fontWeight: current
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 5),
          const Text(
            'تتقدم القنبلة مع الهدايا المرسلة داخل الغرفة.',
            style: TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }
}

class _SeatInvitationCard extends StatelessWidget {
  const _SeatInvitationCard({
    required this.invitation,
    required this.onAccept,
    required this.onDecline,
  });
  final Map<String, dynamic> invitation;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(12, 8, 12, 2),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: HamsatApp.gold.withValues(alpha: .5)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.mic_external_on, color: HamsatApp.gold),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'دعوة للصعود إلى المايك',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'المضيفة تدعوك للمقعد ${invitation['seat_no']}. الدعوة مؤقتة.',
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onAccept,
                child: const Text('قبول والصعود'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: onDecline,
                child: const Text('رفض'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _RoomGiftArtwork extends StatefulWidget {
  const _RoomGiftArtwork({
    required this.animationUrl,
    required this.imageUrl,
    this.showAudioToggle = false,
  });
  final String? animationUrl;
  final String? imageUrl;
  final bool showAudioToggle;

  @override
  State<_RoomGiftArtwork> createState() => _RoomGiftArtworkState();
}

class _RoomGiftArtworkState extends State<_RoomGiftArtwork> {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _audioEnabled = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final url = widget.animationUrl;
    if (url == null || !url.startsWith('http')) return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted) setState(() {});
    } catch (_) {
      await controller.dispose();
      if (identical(_controller, controller)) _controller = null;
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
    if (!_failed && controller != null && controller.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
            if (widget.showAudioToggle)
              Positioned(
                right: 0,
                bottom: 0,
                child: Material(
                  color: Colors.black54,
                  shape: const CircleBorder(),
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    iconSize: 16,
                    tooltip: _audioEnabled
                        ? 'كتم صوت الهدية'
                        : 'تشغيل صوت الهدية',
                    onPressed: () async {
                      final next = !_audioEnabled;
                      await controller.setVolume(next ? 1 : 0);
                      if (mounted) setState(() => _audioEnabled = next);
                    },
                    icon: Icon(
                      _audioEnabled ? Icons.volume_up : Icons.volume_off,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }
    final image = widget.imageUrl;
    if (image != null && image.startsWith('http')) {
      return Image.network(
        image,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.card_giftcard, size: 46, color: HamsatApp.gold),
      );
    }
    return const Center(
      child: Icon(Icons.card_giftcard, size: 46, color: HamsatApp.gold),
    );
  }
}

class _RoomTickerMarquee extends StatefulWidget {
  const _RoomTickerMarquee({required this.text});
  final String text;

  @override
  State<_RoomTickerMarquee> createState() => _RoomTickerMarqueeState();
}

class _RoomTickerMarqueeState extends State<_RoomTickerMarquee>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(1, 0),
      end: const Offset(-1, 0),
    ).animate(_controller),
    child: Text(
      widget.text,
      maxLines: 1,
      softWrap: false,
      style: const TextStyle(color: Colors.white70, fontSize: 12),
    ),
  );
}

class _RoomGiftCannonAnimation extends StatefulWidget {
  const _RoomGiftCannonAnimation();

  @override
  State<_RoomGiftCannonAnimation> createState() =>
      _RoomGiftCannonAnimationState();
}

class _RoomGiftCannonAnimationState extends State<_RoomGiftCannonAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    lowerBound: -.035,
    upperBound: .035,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: const SizedBox(
      width: 150,
      height: 120,
      child: CustomPaint(painter: _HamsatCannonPainter()),
    ),
    builder: (context, child) =>
        Transform.rotate(angle: _controller.value, child: child),
  );
}

class _GiftSparklePainter extends CustomPainter {
  const _GiftSparklePainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = const Color(0xFFFFD77A).withOpacity(1 - progress * .55);
    canvas.drawCircle(center, 22 + progress * 74, halo);
    canvas.drawCircle(center, 34 + progress * 92, halo..strokeWidth = 1.2);
    final ray = Paint()
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF65D8C7).withOpacity(1 - progress * .7);
    final sparkle = Paint()
      ..color = const Color(0xFFFFE8B0).withOpacity(1 - progress * .6);
    for (var i = 0; i < 24; i++) {
      final angle = i * math.pi * 2 / 24;
      final inner = 30 + progress * 12;
      final outer = 46 + progress * 82;
      final start = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final end = Offset(
        center.dx + math.cos(angle) * outer,
        center.dy + math.sin(angle) * outer,
      );
      canvas.drawLine(start, end, ray);
      canvas.drawCircle(end, 1.8 + progress * 2, sparkle);
    }
  }

  @override
  bool shouldRepaint(covariant _GiftSparklePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _BombBurstPainter extends CustomPainter {
  const _BombBurstPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5
      ..color = const Color(0xFFFFC65A).withOpacity(1 - progress * .55);
    final sparkPaint = Paint()
      ..color = const Color(0xFFFFE3A0).withOpacity(1 - progress * .65);
    for (var i = 0; i < 20; i++) {
      final angle = i * math.pi * 2 / 20;
      final inner = 18 + progress * 10;
      final outer = 36 + progress * 58;
      final start = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final end = Offset(
        center.dx + math.cos(angle) * outer,
        center.dy + math.sin(angle) * outer,
      );
      canvas.drawLine(start, end, rayPaint);
      canvas.drawCircle(end, 2.2 + progress * 1.8, sparkPaint);
    }
    final halo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFFF8A32).withOpacity(1 - progress * .7);
    canvas.drawCircle(center, 24 + progress * 48, halo);
  }

  @override
  bool shouldRepaint(covariant _BombBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HamsatCannonPainter extends CustomPainter {
  const _HamsatCannonPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFE89A), Color(0xFFC88722), Color(0xFFFFD66B)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);
    final teal = Paint()..color = const Color(0xFF075A59);
    final dark = Paint()..color = const Color(0xFF10201D);
    final outline = Paint()
      ..color = const Color(0xFFE6B84D)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.22);
    final barrel = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -17), width: 104, height: 38),
      const Radius.circular(12),
    );
    canvas.drawRRect(barrel, teal);
    canvas.drawRRect(barrel, outline);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(-48, -17), width: 17, height: 47),
        const Radius.circular(5),
      ),
      gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(0, 14), width: 118, height: 13),
        const Radius.circular(5),
      ),
      gold,
    );
    for (final x in [-38.0, 38.0]) {
      canvas.drawCircle(Offset(x, 39), 23, teal);
      canvas.drawCircle(Offset(x, 39), 23, outline);
      canvas.drawCircle(Offset(x, 39), 7, gold);
    }
    canvas.drawCircle(const Offset(0, -17), 13, dark);
    canvas.drawCircle(const Offset(0, -17), 13, outline);
    canvas.restore();
    final spark = Paint()
      ..color = const Color(0xFFFFD76A)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(size.width * .18, size.height * .08),
      Offset(size.width * .25, size.height * .02),
      spark,
    );
    canvas.drawLine(
      Offset(size.width * .82, size.height * .12),
      Offset(size.width * .9, size.height * .05),
      spark,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
