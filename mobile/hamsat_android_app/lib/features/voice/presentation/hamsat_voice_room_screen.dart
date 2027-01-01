import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter/services.dart';
import '../../../core/widgets/hamsat_svg_icon.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import '../domain/room_seat_layout.dart';
import 'hamsat_room_games_screen.dart';
import 'hamsat_room_background_screen.dart';
import '../../profile/presentation/hamsat_public_profile_screen.dart';
import '../../shop/presentation/hamsat_shop_screen.dart';

class HamsatVoiceRoomScreen extends StatefulWidget {
  const HamsatVoiceRoomScreen({
    super.key,
    required this.roomId,
    required this.title,
    required this.ownerId,
    required this.seatLimit,
  });

  final String roomId;
  final String title;
  final String ownerId;
  final int seatLimit;

  @override
  State<HamsatVoiceRoomScreen> createState() => _HamsatVoiceRoomScreenState();
}

class _HamsatVoiceRoomScreenState extends State<HamsatVoiceRoomScreen> {
  Room? _voiceRoom;
  RealtimeChannel? _seatChannel;
  RealtimeChannel? _inviteChannel;
  RealtimeChannel? _activityChannel;
  RealtimeChannel? _chatChannel;
  RealtimeChannel? _bombChannel;
  Timer? _heartbeat;
  bool _roomCleanupStarted = false;
  List<Map<String, dynamic>> _seats = [];
  List<Map<String, dynamic>> _members = [];
  List<Map<String, dynamic>> _incomingInvites = [];
  List<Map<String, dynamic>> _activity = [];
  List<Map<String, dynamic>> _roomMessages = [];
  List<Map<String, dynamic>> _giftCatalog = [];
  final Set<String> _seenActivityIds = <String>{};
  final List<Map<String, dynamic>> _giftCelebrationQueue = <Map<String, dynamic>>[];
  Map<String, dynamic>? _activeGiftCelebration;
  Timer? _giftCelebrationTimer;
  Timer? _giftProjectileTimer;
  Map<String, dynamic>? _activeGiftProjectile;
  Map<String, dynamic>? _activeRoomEmoji;
  Timer? _roomEmojiTimer;
  final GlobalKey _roomStageKey = GlobalKey();
  final Map<int, GlobalKey> _seatTileKeys = <int, GlobalKey>{};
  bool _activityPrimed = false;
  Map<String, dynamic>? _bomb;
  Map<String, dynamic>? _dailyRewardStatus;
  bool _claimingDailyReward = false;
  String? _roomBackgroundUrl;
  String? _roomCoverUrl;
  String _seatShape = 'circle';
  int _seatColumns = 5;
  int _bombThreshold = 0;
  final TextEditingController _chatController = TextEditingController();
  bool _sendingChat = false;
  bool _joining = true;
  bool _connected = false;
  bool _canPublish = false;
  bool _muted = false;
  bool _roomAudioMuted = false;
  bool _audioPlaybackEnabled = false;
  bool _speakerOn = true;
  bool _busy = false;
  int _roomSeatLimit = 20;
  int _roomSupportTotal = 0;
  int? _roomPublicId;
  bool _is30MicsUnlocked = false;
  String _roomFeedTab = 'all';

  List<Map<String, dynamic>> get _filteredRoomActivity => _activity.where((event) {
    if (_roomFeedTab == 'all') return true;
    final type = event['event_type']?.toString();
    if (_roomFeedTab == 'gifts') return type == 'gift';
    if (_roomFeedTab == 'notices') return type == 'system';
    return type == 'emoji' || type == 'chat';
  }).toList();
  bool _roomMinimized = false;
  bool _roomLocked = false;
  bool _canModerateRoomMembers = false;
  bool _canManageRoomSeats = false;
  bool _canManageRoomAccess = false;
  final Set<int> _lockedSeatNos = <int>{};
  late String _roomTitle;
  bool _refreshingPublishPermission = false;
  int _roomPeopleLoadGeneration = 0;
  String _status = 'جارٍ الانضمام إلى الغرفة...';
  String? _error;

  SupabaseClient get _client => HamsatSupabase.client;
  String? get _userId => _client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _roomSeatLimit = widget.seatLimit;
    _roomTitle = widget.title;
    _enterRoom();
  }

  Future<void> _enterRoom() async {
    try {
      if (_userId == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      final roomAccess = await _client.from('rooms').select('is_locked')
          .eq('id', widget.roomId).single()
          .timeout(const Duration(seconds: 12));
      final isLocked = roomAccess['is_locked'] == true;
      if (isLocked && _userId != widget.ownerId) {
        final password = await _askRoomPassword();
        if (password == null) throw Exception('تم إلغاء دخول الغرفة.');
        await _client.rpc('join_room_presence', params: {
          'p_room_id': widget.roomId,
          'p_password': password,
        }).timeout(const Duration(seconds: 12));
      } else {
        await _client.rpc('join_room_presence', params: {'p_room_id': widget.roomId})
            .timeout(const Duration(seconds: 12));
      }
      if (mounted) {
        setState(() {
          _roomLocked = isLocked;
          // Open the room immediately after server-side presence succeeds.
          // Optional room data must never hold the entire screen on loading.
          _joining = false;
        });
      }

      // Load each room feature independently. A failure in gifts, activity,
      // backgrounds or rewards must not prevent seats and room controls showing.
      unawaited(_runRoomStartupTask('صلاحيات الغرفة', _refreshRoomAdminState));
      unawaited(_runRoomStartupTask('الأعضاء والمقاعد', _loadRoomPeople));
      unawaited(_runRoomStartupTask('الفعاليات', _loadActivity));
      unawaited(_runRoomStartupTask('الرسائل', _loadRoomMessages));
      unawaited(_runRoomStartupTask('الهدايا', _loadGiftCatalog));
      unawaited(_runRoomStartupTask('القنبلة', _loadBomb));
      unawaited(_runRoomStartupTask('خلفية الغرفة', _loadRoomBackground));
      unawaited(_runRoomStartupTask('المكافأة اليومية', _loadRoomDailyReward));

      _chatChannel = _client.channel('flutter-room-chat-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadRoomMessages(),
        )
        ..subscribe();
      _bombChannel = _client.channel('flutter-room-bomb-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_bombs',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadBomb(),
        )
        ..subscribe();
      _activityChannel = _client.channel('flutter-room-activity-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'room_activity_events',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadActivity(),
        )
        ..subscribe();
      _seatChannel = _client.channel('flutter-room-seats-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_seats',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) {
            // Seat changes must refresh the visible grid, not only mic rights.
            unawaited(_loadRoomPeople());
            unawaited(_refreshPublishPermission());
          },
        )
        ..subscribe();
      _inviteChannel = _client.channel('flutter-room-invites-${widget.roomId}')
        ..onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'room_seat_invitations',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: widget.roomId,
          ),
          callback: (_) => _loadRoomPeople(),
        )
        ..subscribe();
      _heartbeat = Timer.periodic(const Duration(seconds: 30), (_) {
        unawaited(_sendRoomHeartbeat());
      });

      // Audio connects independently; the room UI is already visible.
      unawaited(_connectAudio().catchError((Object error) {
        if (!mounted) return;
        setState(() {
          _connected = false;
          _error = error.toString();
          _status = 'الغرفة مفتوحة، لكن تعذّر الاتصال بالصوت. يمكنك إعادة المحاولة.';
        });
      }));
    } catch (error) {
      if (mounted) setState(() {
        _error = error.toString();
        _status = 'تعذّر دخول الغرفة';
      });
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _sendRoomHeartbeat() async {
    try {
      await _client.rpc(
        'heartbeat_room_presence',
        params: {'p_room_id': widget.roomId},
      );
    } catch (error) {
      // A temporary network failure should not create an unhandled async error.
      // The next heartbeat can restore the room-presence lease.
      debugPrint('HAMSAT room heartbeat failed [room=${widget.roomId}]: $error');
    }
  }

  Future<void> _runRoomStartupTask(
    String feature,
    Future<void> Function() task,
  ) async {
    try {
      await task().timeout(const Duration(seconds: 18));
    } catch (error) {
      // Keep the room usable even when an optional feature/API is unavailable.
      debugPrint('HAMSAT room startup [$feature] failed: $error');
    }
  }

  Future<void> _loadRoomPeople() async {
    // Realtime and startup refreshes can overlap. Only the newest snapshot may
    // replace visible seats; an older, slower response must not roll the grid back.
    final loadGeneration = ++_roomPeopleLoadGeneration;
    // Seat data is the critical room UI state. Optional profile, frame, invite,
    // and gift-ledger queries must never prevent seats from being rendered.
    Map<String, dynamic>? roomConfig;
    try {
      roomConfig = await _client.from('rooms')
          .select('public_id,seat_limit,is_30_mics_unlocked,seat_shape,seat_columns')
          .eq('id', widget.roomId)
          .maybeSingle();
    } catch (error) {
      debugPrint('HAMSAT room config load failed: $error');
    }

    late final List<Map<String, dynamic>> seats;
    try {
      seats = List<Map<String, dynamic>>.from(
        await _client.from('room_seats')
          .select('seat_no,user_id,seated_at')
          .eq('room_id', widget.roomId)
          .order('seat_no'),
      );
    } catch (error) {
      // Keep the last known seat state instead of replacing it with an empty grid.
      debugPrint('HAMSAT room seats load failed [room=${widget.roomId}]: $error');
      return;
    }

    List<Map<String, dynamic>> members = _members;
    try {
      members = List<Map<String, dynamic>>.from(
        await _client.from('room_members')
          .select('user_id,joined_at')
          .eq('room_id', widget.roomId)
          .order('joined_at'),
      );
    } catch (error) {
      debugPrint('HAMSAT room members load failed: $error');
    }

    var inviteRows = _incomingInvites;
    try {
      if (_userId == null) {
        inviteRows = <Map<String, dynamic>>[];
      } else {
        inviteRows = List<Map<String, dynamic>>.from(await _client
            .from('room_seat_invitations')
            .select('id,inviter_id,invitee_id,seat_no,expires_at')
            .eq('room_id', widget.roomId)
            .eq('invitee_id', _userId!)
            .eq('status', 'pending')
            .gt('expires_at', DateTime.now().toUtc().toIso8601String())
            .order('created_at', ascending: false));
      }
    } catch (error) {
      debugPrint('HAMSAT room invitations load failed: $error');
    }

    var supportTotal = _roomSupportTotal;
    try {
      final supportRows = await _client.from('gift_transactions')
          .select('total_price')
          .eq('room_id', widget.roomId);
      supportTotal = (supportRows as List).fold<int>(
        0, (sum, row) => sum + ((row['total_price'] as num?)?.toInt() ?? 0),
      );
    } catch (error) {
      debugPrint('HAMSAT room gift total load failed: $error');
    }

    final ids = <String>{
      ...seats.map((e) => e['user_id'].toString()),
      ...members.map((e) => e['user_id'].toString()),
      ...inviteRows.map((e) => e['inviter_id'].toString()),
    }.where((id) => id.isNotEmpty && id != 'null').toList();

    var profiles = <Map<String, dynamic>>[];
    if (ids.isNotEmpty) {
      try {
        profiles = List<Map<String, dynamic>>.from(await _client.from('profiles')
            .select('id,public_id,display_name,handle,avatar_url,cover_url,country,age,bio,vip_level,wealth_level,charisma_level,equipped_profile_frame_id')
            .inFilter('id', ids));
      } catch (error) {
        debugPrint('HAMSAT room profiles load failed: $error');
      }
    }

    var frameUrls = <String, String?>{};
    final frameIds = profiles
        .map((p) => p['equipped_profile_frame_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (frameIds.isNotEmpty) {
      try {
        final frameRows = List<Map<String, dynamic>>.from(
          await _client.from('shop_items')
              .select('id,image_url')
              .eq('item_type', 'profile_frame')
              .inFilter('id', frameIds),
        );
        frameUrls = {
          for (final row in frameRows)
            row['id'].toString(): row['image_url']?.toString(),
        };
      } catch (error) {
        debugPrint('HAMSAT room frames load failed: $error');
      }
    }

    final byId = {
      for (final p in profiles)
        p['id'].toString(): {
          ...p,
          'profile_frame_url': frameUrls[p['equipped_profile_frame_id']?.toString()],
        },
    };
    if (!mounted || loadGeneration != _roomPeopleLoadGeneration) return;
    setState(() {
      if (roomConfig != null) {
        _roomPublicId = (roomConfig['public_id'] as num?)?.toInt();
        _roomSeatLimit = (roomConfig['seat_limit'] as num?)?.toInt() ?? _roomSeatLimit;
        _is30MicsUnlocked = roomConfig['is_30_mics_unlocked'] == true;
        _seatShape = roomConfig['seat_shape']?.toString() == 'square' ? 'square' : 'circle';
        _seatColumns = (roomConfig['seat_columns'] as num?)?.toInt() == 6 ? 6 : 5;
      }
      _roomSupportTotal = supportTotal;
      _seats = seats.map((s) => {...s, 'profile': byId[s['user_id'].toString()]}).toList();
      _members = members.map((m) => {
        ...m,
        'profile': byId[m['user_id'].toString()] ?? m['profile'],
      }).toList();
      _incomingInvites = inviteRows.map((invite) => {
        ...invite,
        'profile': byId[invite['inviter_id'].toString()],
      }).toList();
    });
  }

  Future<void> _loadRoomDailyReward() async {
    try {
      final result = await _client.rpc('get_room_daily_reward_status', params: {
        'p_room_id': widget.roomId,
      });
      if (!mounted) return;
      setState(() => _dailyRewardStatus = Map<String, dynamic>.from(result as Map));
    } catch (_) {
      // Daily reward is optional; a missing permission must not block room entry.
    }
  }

  Future<void> _claimRoomDailyReward() async {
    if (_claimingDailyReward) return;
    final status = _dailyRewardStatus;
    if (status == null || status['active'] != true || status['claimed'] == true) return;
    setState(() => _claimingDailyReward = true);
    try {
      final result = await _client.rpc('claim_room_daily_reward', params: {
        'p_room_id': widget.roomId,
      });
      final reward = Map<String, dynamic>.from(result as Map);
      if (mounted) {
        setState(() => _dailyRewardStatus = {
          ...?_dailyRewardStatus,
          'claimed': true,
          'amount': reward['amount'] ?? status['amount'],
        });
        _notice('استلمتِ ${reward['amount'] ?? status['amount'] ?? 10} عملات إضافية كمكافأة يومية من الغرفة.');
      }
    } catch (error) {
      if (mounted) {
        _notice(error.toString().contains('بالفعل')
          ? 'استلمتِ مكافأة هذه الغرفة اليوم بالفعل.'
          : 'تعذّر استلام المكافأة: $error');
        await _loadRoomDailyReward();
      }
    } finally {
      if (mounted) setState(() => _claimingDailyReward = false);
    }
  }

  Widget _roomDailyRewardCard() {
    final status = _dailyRewardStatus;
    if (status == null || status['active'] != true) return const SizedBox.shrink();
    final claimed = status['claimed'] == true;
    final amount = (status['amount'] as num?)?.toInt() ?? 10;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
      child: InkWell(
        onTap: claimed || _claimingDailyReward ? null : _claimRoomDailyReward,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xCC24180F),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .32)),
          ),
          child: Row(
            textDirection: TextDirection.rtl,
            children: [
              const Icon(Icons.card_giftcard_rounded, color: HamsatColors.gold, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  claimed ? 'تم استلام مكافأة الغرفة اليومية' : 'مكافأتك اليومية: $amount عملات إضافية',
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
              if (_claimingDailyReward)
                const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: HamsatColors.gold))
              else
                Text(claimed ? 'مستلمة' : 'استلام',
                  style: TextStyle(color: claimed ? Colors.white54 : HamsatColors.gold, fontSize: 11, fontWeight: FontWeight.w900)),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadBomb() async {
    try {
      await _client.rpc('refresh_room_bomb', params: {'p_room_id': widget.roomId});
      final rows = await _client.from('room_bombs')
          .select('level,progress,ends_at')
          .eq('room_id', widget.roomId)
          .maybeSingle();
      final level = (rows?['level'] as num?)?.toInt() ?? 1;
      final config = await _client.from('room_bomb_levels')
          .select('threshold')
          .eq('level', level)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _bomb = rows == null ? null : Map<String, dynamic>.from(rows);
        _bombThreshold = (config?['threshold'] as num?)?.toInt() ?? 0;
      });
    } catch (_) {
      // Keep the room usable if this optional legacy feature is unavailable.
    }
  }

  Widget _roomBombCard() {
    final bomb = _bomb;
    if (bomb == null || _bombThreshold <= 0) return const SizedBox.shrink();
    final level = (bomb['level'] as num?)?.toInt() ?? 1;
    final progress = (bomb['progress'] as num?)?.toInt() ?? 0;
    final ratio = (progress / _bombThreshold).clamp(0.0, 1.0).toDouble();
    final endsAt = DateTime.tryParse(bomb['ends_at']?.toString() ?? '');
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1C140C),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.local_fire_department_rounded, color: HamsatColors.gold),
          const SizedBox(width: 8),
          Text('قنبلة الغرفة • المستوى $level / 5',
            style: const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('${(ratio * 100).round()}%',
            style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 9,
            backgroundColor: Colors.white12,
            valueColor: const AlwaysStoppedAnimation<Color>(HamsatColors.gold),
          ),
        ),
        const SizedBox(height: 7),
        Text('$progress / $_bombThreshold نقطة',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white70, fontSize: 12)),
        if (endsAt != null)
          Text('تنتهي: ${endsAt.toLocal().toString().substring(0, 16)}',
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Colors.white38, fontSize: 10)),
      ]),
    );
  }

  Future<void> _loadRoomBackground() async {
    try {
      final room = await _client.from('rooms')
          .select('background_item_id,cover_url')
          .eq('id', widget.roomId)
          .maybeSingle();
      if (room == null) return;
      final itemId = room['background_item_id']?.toString();
      String? imageUrl = room['cover_url']?.toString();
      if (itemId != null && itemId.isNotEmpty) {
        final item = await _client.from('shop_items')
            .select('image_url')
            .eq('id', itemId)
            .maybeSingle();
        imageUrl = item?['image_url']?.toString() ?? imageUrl;
      }
      if (mounted) setState(() {
        _roomCoverUrl = room['cover_url']?.toString();
        _roomBackgroundUrl = imageUrl;
      });
    } catch (_) {
      // Background decoration must never block room entry or voice.
    }
  }

  Widget _roomBackgroundCard() => InkWell(
    borderRadius: BorderRadius.circular(18),
    onTap: _userId == widget.ownerId ? _openRoomBackground : null,
    child: Container(
      height: 66,
      decoration: BoxDecoration(
        color: const Color(0xFF1C140C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
        image: _roomBackgroundUrl != null && _roomBackgroundUrl!.isNotEmpty
          ? DecorationImage(image: NetworkImage(_roomBackgroundUrl!), fit: BoxFit.cover,
              colorFilter: ColorFilter.mode(Colors.black.withValues(alpha: .42), BlendMode.darken))
          : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(children: [
          const Icon(Icons.wallpaper_rounded, color: HamsatColors.gold, size: 21),
          const SizedBox(width: 10),
          Expanded(child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('خلفية الغرفة', style: TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 4),
              Text(_userId == widget.ownerId ? 'اختاري خلفية مجانية أو مميزة' : 'خلفية الغرفة الحالية',
                style: const TextStyle(color: Colors.white70, fontSize: 11)),
            ],
          )),
          if (_userId == widget.ownerId) const Icon(Icons.chevron_left, color: HamsatColors.gold),
        ]),
      ),
    ),
  );

  Future<void> _loadRoomMessages() async {
    try {
      final rows = List<Map<String, dynamic>>.from(await _client
        .from('room_messages')
        .select('id,user_id,body,created_at')
        .eq('room_id', widget.roomId)
        .order('created_at', ascending: false)
        .limit(60));
      final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
      final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
        List<Map<String, dynamic>>.from(await _client.from('profiles')
          .select('id,display_name,avatar_url,equipped_profile_frame_id')
          .inFilter('id', ids));
      final frameIds = profiles
          .map((p) => p['equipped_profile_frame_id']?.toString() ?? '')
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();
      final frameRows = frameIds.isEmpty
          ? <Map<String, dynamic>>[]
          : List<Map<String, dynamic>>.from(await _client.from('shop_items')
              .select('id,image_url')
              .eq('item_type', 'profile_frame')
              .inFilter('id', frameIds));
      final frameUrls = {
        for (final row in frameRows)
          row['id'].toString(): row['image_url']?.toString(),
      };
      final byId = {
        for (final p in profiles)
          p['id'].toString(): {
            ...p,
            'profile_frame_url': frameUrls[p['equipped_profile_frame_id']?.toString()],
          },
      };
      if (mounted) setState(() => _roomMessages = rows.reversed.map((r) => {
        ...r,
        'profile': byId[r['user_id'].toString()],
      }).toList());
    } catch (_) {}
  }

  static const Set<String> _premiumVideoGiftIds = {
    'luxury_spirit',
    'luxury_queen',
    'luxury_palace',
    'luxury_cannon_gift',
  };

  String _giftPickerCategory(Map<String, dynamic> gift) {
    final id = gift['id']?.toString() ?? '';
    final category = gift['category']?.toString().toLowerCase() ?? '';
    if ((gift['price'] as num?)?.toInt() == 0) return 'free';
    if (category == 'cp') return 'cp';
    // Keep every premium/special and luxury video gift in its own tab.
    if (_premiumVideoGiftIds.contains(id) ||
        category == 'premium' || category == 'special' ||
        id.startsWith('luxury_')) return 'premium';
    if (id.startsWith('lucky_') || category == 'lucky') return 'lucky';
    if (category == 'custom') return 'custom';
    return 'fixed';
  }

  int _giftCategoryOrder(String? category) {
    switch (category) {
      case 'gift':
        return 0;
      case 'free':
        return -1;
      case 'app':
      case 'fixed':
        return 0;
      case 'lucky':
        return 1;
      case 'custom':
        return 2;
      case 'premium':
      case 'special':
        return 3;
      default:
        return 4;
    }
  }

  String _giftCategoryLabel(String? category) {
    switch (category) {
      case 'gift':
        return 'ثابتة';
      case 'free':
        return 'مجانية';
      case 'app':
      case 'fixed':
        return 'ثابتة';
      case 'lucky':
        return 'الحظ';
      case 'custom':
        return 'مخصصة';
      case 'cp':
        return 'CP';
      case 'premium':
      case 'special':
        return 'فخمة';
      default:
        return category ?? 'هدية';
    }
  }

  String _giftDisplayName(Map<String, dynamic> gift) {
    final name = (gift['name'] ?? 'هدية').toString().trim();
    final shortName = name
        .replaceFirst(RegExp(r'^هدية\s+(?:ثابتة|الحظ)\s*'), '')
        .trim();
    if (shortName.isEmpty || shortName == name) return name;
    return 'هدية $shortName';
  }

  Widget _giftFallbackArt(Map<String, dynamic>? gift, {double size = 27}) {
    final icon = gift?['icon']?.toString() ?? '';
    const namedIcons = <String, IconData>{
      'flower-2': Icons.local_florist_rounded,
      'car-front': Icons.directions_car_filled_rounded,
      'gem': Icons.diamond_rounded,
    };
    final materialIcon = namedIcons[icon];
    if (materialIcon != null) {
      return Icon(materialIcon, size: size, color: HamsatColors.gold);
    }
    return Text(
      icon.isEmpty ? '🎁' : icon,
      style: TextStyle(fontSize: size),
      textAlign: TextAlign.center,
    );
  }

  Future<void> _loadGiftCatalog() async {
    try {
      final rows = List<Map<String, dynamic>>.from(await _client
        .from('gifts')
        .select('id,name,price,icon,category,image_url,animation_url')
        .eq('active', true)
        .order('price'));
      rows.sort((a, b) {
        final categoryOrder = _giftCategoryOrder(a['category']?.toString())
            .compareTo(_giftCategoryOrder(b['category']?.toString()));
        if (categoryOrder != 0) return categoryOrder;
        return ((a['price'] as num?)?.toInt() ?? 0)
            .compareTo((b['price'] as num?)?.toInt() ?? 0);
      });
      if (mounted) setState(() => _giftCatalog = rows);
    } catch (_) {}
  }

  Future<void> _sendRoomMessage() async {
    final body = _chatController.text.trim();
    final userId = _userId;
    if (body.isEmpty || userId == null || _sendingChat) return;
    if (body.length > 1000) {
      _notice('الرسالة لا تتجاوز 1000 حرف.');
      return;
    }
    setState(() => _sendingChat = true);
    try {
      await _client.from('room_messages').insert({
        'room_id': widget.roomId,
        'user_id': userId,
        'body': body,
      });
      _chatController.clear();
      await _loadRoomMessages();
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الرسالة: $error');
    } finally {
      if (mounted) setState(() => _sendingChat = false);
    }
  }

  String _newGiftRequestId() {
    final random = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _sendGift(String recipientId, String giftId, int quantity) async {
    try {
      final result = await _client.rpc('send_room_gift', params: {
        'p_room_id': widget.roomId,
        'p_recipient': recipientId,
        'p_gift_id': giftId,
        'p_quantity': quantity,
        'p_request_id': _newGiftRequestId(),
      });
      _startGiftProjectile({
        'target_user_id': recipientId,
        'payload': {'gift_id': giftId, 'quantity': quantity},
      });
      await _loadActivity();
      if (mounted) {
        final data = Map<String, dynamic>.from(result as Map);
        _notice('تم إرسال الهدية. الإجمالي: ${data['total_price'] ?? ''}');
      }
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الهدية: $error');
    }
  }

  Future<void> _sendGiftToAll(String giftId, int quantity) async {
    final recipients = _seats.where((seat) =>
      seat['user_id']?.toString().isNotEmpty == true &&
      seat['user_id'].toString() != _userId,
    ).toList();
    if (recipients.isEmpty) {
      _notice('لا يوجد أعضاء آخرون على مقاعد المايك لإرسال الهدية لهم.');
      return;
    }
    try {
      final result = await _client.rpc('send_room_gift_to_all', params: {
        'p_room_id': widget.roomId,
        'p_gift_id': giftId,
        'p_quantity': quantity,
        'p_request_id': _newGiftRequestId(),
      });
      _startGiftProjectile({
        'payload': {'gift_id': giftId, 'quantity': quantity, 'all_recipients': true},
      });
      await _loadActivity();
      if (mounted) {
        final data = Map<String, dynamic>.from(result as Map);
        _notice('أُرسلت الهدية إلى ${data['recipients_count'] ?? 0} أعضاء.');
      }
    } catch (error) {
      if (mounted) _notice('تعذر إرسال الهدية للجميع: $error');
    }
  }

  Future<void> _openGiftPicker({String? recipientId, String? recipientName}) async {
    if (_giftCatalog.isEmpty) {
      await _loadGiftCatalog();
    }
    if (!mounted || _giftCatalog.isEmpty) {
      _notice('لا توجد هدايا متاحة حالياً.');
      return;
    }
    var walletBalance = 0;
    try {
      final wallet = await _client.from('wallets')
          .select('balance')
          .eq('user_id', _userId!)
          .maybeSingle();
      walletBalance = (wallet?['balance'] as num?)?.toInt() ?? 0;
    } catch (_) {
      // Keep the gift picker available if the optional balance read is blocked.
    }

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF100802),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: HamsatColors.border),
      ),
      builder: (sheetContext) {
        String activeCategory = 'gift';
        String? selectedGiftId;
        String? activeRecipientId = recipientId;
        String? activeRecipientName = recipientName;
        int quantity = 1;
        const quantities = [1, 10, 99];
        const categories = <String>['gift', 'premium', 'lucky', 'cp'];

        return StatefulBuilder(
          builder: (context, setSheetState) {
            final visibleGifts = _giftCatalog.where((gift) {
              final category = _giftPickerCategory(gift);
              if (activeCategory == 'gift') {
                return category == 'free' || category == 'fixed' ||
                    category == 'custom';
              }
              return category == activeCategory;
            }).toList();
            final selectedMatches = _giftCatalog.where(
              (gift) => gift['id'].toString() == selectedGiftId,
            ).toList();
            final selectedGift = selectedMatches.isEmpty ? null : selectedMatches.first;

            return SafeArea(
              child: SizedBox(
                height: MediaQuery.of(sheetContext).size.height * .84,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                      child: Row(
                        children: [
                          const HamsatSvgIcon(name: 'gift', size: 23),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              activeRecipientId == null
                                  ? 'إهداء جميع الجالسين'
                                  : 'إهداء إلى ${activeRecipientName ?? 'عضو'}',
                              style: const TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close, color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 58,
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        scrollDirection: Axis.horizontal,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setSheetState(() {
                              activeRecipientId = null;
                              activeRecipientName = null;
                            }),
                            child: Container(
                              width: 64,
                              margin: const EdgeInsets.only(right: 7),
                              decoration: BoxDecoration(
                                color: activeRecipientId == null
                                    ? HamsatColors.gold.withValues(alpha: .18)
                                    : const Color(0xFF24180F),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: activeRecipientId == null ? HamsatColors.gold : HamsatColors.border),
                              ),
                              child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                Icon(Icons.groups_rounded, color: HamsatColors.gold, size: 22),
                                SizedBox(height: 2),
                                Text('للجميع', style: TextStyle(color: Colors.white, fontSize: 9)),
                              ]),
                            ),
                          ),
                          for (final seat in _seats.where((s) => s['user_id']?.toString().isNotEmpty == true))
                            Builder(builder: (context) {
                              final profile = seat['profile'] as Map<String, dynamic>?;
                              final id = seat['user_id'].toString();
                              final name = (profile?['display_name'] ?? 'عضو').toString();
                              final active = activeRecipientId == id;
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setSheetState(() {
                                  activeRecipientId = id;
                                  activeRecipientName = name;
                                }),
                                child: Container(
                                  width: 58,
                                  margin: const EdgeInsets.only(right: 7),
                                  decoration: BoxDecoration(
                                    color: active ? HamsatColors.gold.withValues(alpha: .18) : const Color(0xFF24180F),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: active ? HamsatColors.gold : HamsatColors.border),
                                  ),
                                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundImage: (profile?['avatar_url']?.toString().isNotEmpty == true)
                                          ? NetworkImage(profile!['avatar_url'].toString())
                                          : null,
                                      child: (profile?['avatar_url']?.toString().isNotEmpty == true)
                                          ? null : const Icon(Icons.person, size: 16, color: HamsatColors.gold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 8)),
                                  ]),
                                ),
                              );
                            }),
                          if (!_seats.any((seat) => seat['user_id']?.toString() == widget.ownerId))
                            Builder(builder: (context) {
                              final host = _members.where((member) => member['user_id']?.toString() == widget.ownerId).firstOrNull;
                              final profile = host?['profile'] as Map<String, dynamic>?;
                              final active = activeRecipientId == widget.ownerId;
                              final name = (profile?['display_name'] ?? 'المضيف').toString();
                              return InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setSheetState(() {
                                  activeRecipientId = widget.ownerId;
                                  activeRecipientName = name;
                                }),
                                child: Container(
                                  width: 58,
                                  margin: const EdgeInsets.only(right: 7),
                                  decoration: BoxDecoration(
                                    color: active ? HamsatColors.gold.withValues(alpha: .18) : const Color(0xFF24180F),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: active ? HamsatColors.gold : HamsatColors.border),
                                  ),
                                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                    CircleAvatar(
                                      radius: 15,
                                      backgroundImage: (profile?['avatar_url']?.toString().isNotEmpty == true)
                                          ? NetworkImage(profile!['avatar_url'].toString())
                                          : null,
                                      child: (profile?['avatar_url']?.toString().isNotEmpty == true)
                                          ? null : const Icon(Icons.person, size: 16, color: HamsatColors.gold),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white, fontSize: 8)),
                                  ]),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    if (activeCategory == 'lucky')
                      Container(
                        margin: const EdgeInsets.fromLTRB(14, 2, 14, 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF49351D), Color(0xFF24180F)],
                          ),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: HamsatColors.gold.withValues(alpha: .55)),
                        ),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('فوز جائزة الهدية المحظوظة',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
                            SizedBox(height: 4),
                            Text('قدّم هدايا الحظ واحصل على مكافآت وفق نتيجة السيرفر.',
                              textDirection: TextDirection.rtl,
                              style: TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final active = category == activeCategory;
                          return ChoiceChip(
                            label: Text(_giftCategoryLabel(category)),
                            selected: active,
                            onSelected: (_) => setSheetState(() {
                              activeCategory = category;
                              selectedGiftId = null;
                            }),
                            selectedColor: HamsatColors.gold,
                            backgroundColor: const Color(0xFF2B2116),
                            labelStyle: TextStyle(
                              color: active ? const Color(0xFF21170A) : const Color(0xFFE8D7B7),
                              fontWeight: FontWeight.w700,
                            ),
                            side: BorderSide(
                              color: active ? HamsatColors.gold : HamsatColors.border,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (activeCategory == 'custom')
                      const Expanded(
                        child: Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'الهدايا المخصصة ستظهر هنا عند توفرها.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white54, fontSize: 13),
                            ),
                          ),
                        ),
                      )
                    else
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        itemCount: visibleGifts.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          mainAxisSpacing: 9,
                          crossAxisSpacing: 8,
                          childAspectRatio: .78,
                        ),
                        itemBuilder: (context, index) {
                          final gift = visibleGifts[index];
                          final giftId = gift['id'].toString();
                          final selected = giftId == selectedGiftId;
                          final imageUrl = gift['image_url']?.toString();
                          return InkWell(
                            borderRadius: BorderRadius.circular(13),
                            onTap: () => setSheetState(() => selectedGiftId = giftId),
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: selected
                                    ? HamsatColors.gold.withValues(alpha: .13)
                                    : const Color(0xFF24180F),
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: selected ? HamsatColors.gold : HamsatColors.border,
                                  width: selected ? 1.6 : .8,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: imageUrl != null && imageUrl.isNotEmpty
                                        ? Image.network(
                                            imageUrl,
                                            fit: BoxFit.contain,
                                            errorBuilder: (_, __, ___) => Center(
                                              child: _giftFallbackArt(gift),
                                            ),
                                          )
                                        : Center(
                                            child: _giftFallbackArt(gift),
                                          ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _giftDisplayName(gift),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Color(0xFFFFFFFF),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    gift['price'].toString(),
                                    maxLines: 1,
                                    style: const TextStyle(
                                      color: HamsatColors.gold,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                      decoration: const BoxDecoration(
                        color: Color(0xFF21170D),
                        border: Border(top: BorderSide(color: HamsatColors.border)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Text('الكمية', style: TextStyle(color: Colors.white70)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Wrap(
                                  spacing: 5,
                                  runSpacing: 4,
                                  children: quantities.map((value) {
                                    final active = quantity == value;
                                    return ChoiceChip(
                                      label: Text(value.toString()),
                                      selected: active,
                                      onSelected: (_) => setSheetState(() => quantity = value),
                                      selectedColor: HamsatColors.gold,
                                      backgroundColor: const Color(0xFF302416),
                                      labelStyle: TextStyle(
                                        color: active ? const Color(0xFF21170A) : Colors.white70,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                    );
                                  }).toList(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 9),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const HamsatSvgIcon(name: 'coins', size: 17),
                              const SizedBox(width: 5),
                              Text('رصيدك: $walletBalance',
                                style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 12)),
                              const SizedBox(width: 7),
                              InkWell(
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const HamsatShopScreen()));
                                },
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.add_circle_rounded, color: HamsatColors.gold, size: 16),
                                    SizedBox(width: 3),
                                    Text('شحن', style: TextStyle(color: HamsatColors.gold, fontSize: 11, fontWeight: FontWeight.w800)),
                                  ]),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: selectedGift == null
                                ? null
                                : () async {
                                    final giftId = selectedGift['id'].toString();
                                    Navigator.pop(sheetContext);
                                    if (activeRecipientId == null) {
                                      await _sendGiftToAll(giftId, quantity);
                                    } else {
                                      await _sendGift(activeRecipientId!, giftId, quantity);
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              backgroundColor: HamsatColors.gold,
                              foregroundColor: const Color(0xFF21170A),
                              disabledBackgroundColor: const Color(0xFF4A3B27),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                            ),
                            child: Text(
                              selectedGift == null
                                  ? 'اختر هدية'
                                  : 'إرسال الهدية • ${selectedGift['price']} × $quantity',
                              style: const TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _loadActivity() async {
    try {
      final rows = List<Map<String, dynamic>>.from(await _client
        .from('room_activity_events')
        .select('id,actor_id,target_user_id,event_type,payload,created_at')
        .eq('room_id', widget.roomId)
        .order('created_at', ascending: false)
        .limit(30));
      final ordered = rows.reversed.toList();
      final freshEvents = <Map<String, dynamic>>[];
      for (final event in ordered) {
        final id = event['id']?.toString();
        if (id == null || id.isEmpty || !_seenActivityIds.add(id)) continue;
        if (_activityPrimed &&
            (event['event_type'] == 'gift' ||
             event['event_type'] == 'user_video_entrance')) {
          freshEvents.add(event);
        }
        if (_activityPrimed && event['event_type'] == 'emoji') {
          _showRoomEmoji(event);
        }
      }
      _activityPrimed = true;
      if (!mounted) return;
      setState(() => _activity = ordered);
      if (freshEvents.isNotEmpty) {
        _giftCelebrationQueue.addAll(freshEvents);
        _playNextGiftCelebration();
      }
    } catch (_) {}
  }

  void _showRoomEmoji(Map<String, dynamic> event) {
    if (!mounted) return;
    _roomEmojiTimer?.cancel();
    setState(() => _activeRoomEmoji = event);
    _roomEmojiTimer = Timer(const Duration(milliseconds: 2300), () {
      if (mounted) setState(() => _activeRoomEmoji = null);
    });
  }

  Widget _roomEmojiOverlay() {
    final event = _activeRoomEmoji!;
    final payload = event['payload'] is Map
        ? Map<String, dynamic>.from(event['payload'] as Map)
        : <String, dynamic>{};
    final emoji = (payload['emoji'] ?? payload['value'] ?? '✨').toString();
    final actorId = event['actor_id']?.toString();
    final actor = _members.where((member) => member['user_id']?.toString() == actorId)
        .map((member) => (member['profile']?['display_name'] ?? '').toString())
        .firstOrNull;
    final targetSeat = _seats.where(
      (seat) => seat['user_id']?.toString() == actorId,
    ).firstOrNull;
    final seatNumber = (targetSeat?['seat_no'] as num?)?.toInt();
    final targetContext = seatNumber == null
        ? null
        : _seatTileKeys[seatNumber]?.currentContext;
    final targetBox = targetContext?.findRenderObject();
    final stageBox = _roomStageKey.currentContext?.findRenderObject();
    Offset? target;
    if (targetBox is RenderBox && targetBox.hasSize &&
        stageBox is RenderBox && stageBox.hasSize) {
      target = stageBox.globalToLocal(
        targetBox.localToGlobal(targetBox.size.center(Offset.zero)),
      );
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final center = target == null
                ? Offset(constraints.maxWidth / 2, constraints.maxHeight * .38)
                : Offset(
                    target.dx.clamp(58.0, constraints.maxWidth - 58.0).toDouble(),
                    target.dy.clamp(58.0, constraints.maxHeight - 58.0).toDouble(),
                  );
            return Stack(children: [
              Positioned(
                left: center.dx - 65,
                top: center.dy - 65,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(event['id']?.toString() ??
                      event['created_at']?.toString() ?? emoji),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 2200),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, child) {
                    final entrance = Curves.elasticOut.transform(
                      (progress / .42).clamp(0.0, 1.0),
                    );
                    final fade = progress < .12
                        ? progress / .12
                        : progress > .88 ? (1 - progress) / .12 : 1.0;
                    return Opacity(
                      opacity: fade.clamp(0.0, 1.0),
                      child: Transform.translate(
                        offset: Offset(0, -18 * progress),
                        child: Transform.scale(
                          scale: .62 + (.38 * entrance),
                          child: Transform.rotate(
                            angle: math.sin(progress * math.pi * 4) * .045,
                            child: child,
                          ),
                        ),
                      ),
                    );
                  },
                  child: SizedBox(
                    width: 130,
                    height: 130,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 112,
                          height: 112,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: RadialGradient(
                              colors: [
                                const Color(0xFFFFE9A6).withValues(alpha: .30),
                                const Color(0xFFF5B727).withValues(alpha: .13),
                                const Color(0xFF8C5304).withValues(alpha: .02),
                              ],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF5B727).withValues(alpha: .38),
                                blurRadius: 34,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 94,
                          height: 94,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xE8171009),
                            border: Border.all(
                              color: const Color(0xFFFFE47A),
                              width: 1.8,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFF5B727).withValues(alpha: .28),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                              const BoxShadow(
                                color: Colors.black54,
                                blurRadius: 12,
                                offset: Offset(0, 7),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: _roomEmojiAssets[emoji] != null
                              ? Image.asset(
                                  _roomEmojiAssets[emoji]!,
                                  width: 76,
                                  height: 76,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Text(
                                    '✨',
                                    style: TextStyle(fontSize: 68, height: 1),
                                  ),
                                )
                              : Text(
                                  emoji,
                                  style: const TextStyle(
                                    fontSize: 68,
                                    height: 1,
                                    shadows: [
                                      Shadow(color: Color(0xFFFFD76A), blurRadius: 18),
                                      Shadow(color: Colors.black54, blurRadius: 7, offset: Offset(0, 4)),
                                    ],
                                  ),
                                ),
                        ),
                        const Positioned(
                          top: 12,
                          right: 17,
                          child: Icon(Icons.auto_awesome, size: 17, color: Color(0xFFFFF1B8)),
                        ),
                        const Positioned(
                          bottom: 14,
                          left: 13,
                          child: Icon(Icons.star_rounded, size: 14, color: Color(0xFFF5B727)),
                        ),
                        const Positioned(
                          top: 31,
                          left: 5,
                          child: Icon(Icons.circle, size: 5, color: Color(0xFFFFE47A)),
                        ),
                        const Positioned(
                          bottom: 27,
                          right: 5,
                          child: Icon(Icons.circle, size: 4, color: Color(0xFFFFE47A)),
                        ),
                        if (actor?.isNotEmpty == true)
                          Positioned(
                            bottom: 0,
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 126),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xF21A1008),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xCCF5B727)),
                              ),
                              child: Text(
                                actor!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFFFE7A0),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ]);
          },
        ),
      ),
    );
  }

  void _startGiftProjectile(Map<String, dynamic> event) {
    if (!mounted) return;
    _giftProjectileTimer?.cancel();
    setState(() => _activeGiftProjectile = event);
    _giftProjectileTimer = Timer(const Duration(milliseconds: 1180), () {
      if (!mounted) return;
      setState(() => _activeGiftProjectile = null);
      _playNextGiftCelebration();
    });
  }

  bool _isPremiumVideoGiftEvent(Map<String, dynamic> event) {
    final payload = event['payload'] is Map
        ? Map<String, dynamic>.from(event['payload'] as Map)
        : <String, dynamic>{};
    if (event['event_type'] == 'user_video_entrance') {
      final entranceUrl = payload['video_url']?.toString() ?? '';
      return entranceUrl.startsWith('https://') &&
          RegExp(r'\.(mp4|webm|mov)(?:[?#]|$)', caseSensitive: false)
              .hasMatch(entranceUrl);
    }
    final giftId = payload['gift_id']?.toString();
    final gift = _giftCatalog.where((item) => item['id'].toString() == giftId).firstOrNull;
    final url = gift?['animation_url']?.toString() ?? '';
    return _premiumVideoGiftIds.contains(giftId) &&
        url.startsWith('https://') &&
        RegExp(r'\.(mp4|webm|mov)(?:[?#]|$)', caseSensitive: false).hasMatch(url);
  }

  void _finishGiftCelebration() {
    if (!mounted || _activeGiftCelebration == null) return;
    _giftCelebrationTimer?.cancel();
    setState(() => _activeGiftCelebration = null);
    _playNextGiftCelebration();
  }

  void _playNextGiftCelebration() {
    if (!mounted || _activeGiftCelebration != null ||
        _activeGiftProjectile != null || _giftCelebrationQueue.isEmpty) return;
    final event = _giftCelebrationQueue.removeAt(0);
    setState(() => _activeGiftCelebration = event);
    _giftCelebrationTimer?.cancel();
    // Premium videos advance on their actual playback completion. A long
    // fallback prevents a broken remote video from blocking the room queue.
    final duration = _isPremiumVideoGiftEvent(event)
        ? const Duration(seconds: 30)
        : const Duration(milliseconds: 4300);
    _giftCelebrationTimer = Timer(duration, _finishGiftCelebration);
  }

  Widget _giftProjectileOverlay() {
    final event = _activeGiftProjectile!;
    final payload = event['payload'] is Map
        ? Map<String, dynamic>.from(event['payload'] as Map)
        : <String, dynamic>{};
    final giftId = payload['gift_id']?.toString();
    final gift = _giftCatalog.where((item) => item['id'].toString() == giftId).firstOrNull;
    final imageUrl = gift?['image_url']?.toString();
    final targetId = event['target_user_id']?.toString();
    final targetSeat = _seats.where((seat) => seat['user_id']?.toString() == targetId).firstOrNull;
    final seatNumber = (targetSeat?['seat_no'] as num?)?.toInt();
    final targetContext = seatNumber == null ? null : _seatTileKeys[seatNumber]?.currentContext;
    final targetBox = targetContext?.findRenderObject();
    final stageBox = _roomStageKey.currentContext?.findRenderObject();
    Offset? target;
    if (targetBox is RenderBox && targetBox.hasSize && stageBox is RenderBox && stageBox.hasSize) {
      target = stageBox.globalToLocal(targetBox.localToGlobal(targetBox.size.center(Offset.zero)));
    }

    return Positioned.fill(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final start = Offset(size.width * .5 - 68, size.height - 86);
            final end = target == null
                ? Offset(size.width * .5, size.height * .38)
                : Offset(
                    target.dx.clamp(30.0, size.width - 30.0).toDouble(),
                    target.dy.clamp(30.0, size.height - 30.0).toDouble(),
                  );
            final control = Offset(
              (start.dx + end.dx) / 2,
              (start.dy < end.dy ? start.dy : end.dy) - 90,
            );
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 18,
                  child: Center(
                    child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xF2291D10),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: HamsatColors.gold, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: HamsatColors.gold.withValues(alpha: .32),
                          blurRadius: 18,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      CustomPaint(
                        size: Size(52, 40),
                        painter: _HamsatGiftCannonPainter(),
                      ),
                      SizedBox(width: 7),
                      Text('مدفع الهدايا', style: TextStyle(
                        color: Color(0xFFFFE58A), fontSize: 11, fontWeight: FontWeight.w900)),
                    ]),
                    ),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1180),
                  curve: Curves.easeInOutCubic,
                  builder: (context, progress, child) {
                    final inverse = 1 - progress;
                    final point = Offset(
                      inverse * inverse * start.dx +
                          2 * inverse * progress * control.dx +
                          progress * progress * end.dx,
                      inverse * inverse * start.dy +
                          2 * inverse * progress * control.dy +
                          progress * progress * end.dy,
                    );
                    return Positioned(
                      left: point.dx - 28,
                      top: point.dy - 28,
                      child: Opacity(
                        opacity: progress > .9 ? ((1 - progress) / .1).clamp(.25, 1).toDouble() : 1,
                        child: Transform.rotate(
                          angle: progress * .55 - .25,
                          child: Container(
                            width: 56,
                            height: 56,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: const Color(0xFF21170D),
                              border: Border.all(color: HamsatColors.gold, width: 1.5),
                              boxShadow: [
                                BoxShadow(
                                  color: HamsatColors.gold.withValues(alpha: .55),
                                  blurRadius: 22,
                                  spreadRadius: 3,
                                ),
                              ],
                            ),
                            child: _RoomGiftActivityArt(
                              imageUrl: imageUrl,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _giftCelebrationOverlay() {
    final event = _activeGiftCelebration!;
    final payload = event['payload'] is Map
        ? Map<String, dynamic>.from(event['payload'] as Map)
        : <String, dynamic>{};
    final isEntranceEvent = event['event_type'] == 'user_video_entrance';
    final giftId = payload['gift_id']?.toString();
    final gift = _giftCatalog.where((item) => item['id'].toString() == giftId).firstOrNull;
    final actorId = event['actor_id']?.toString();
    final targetId = event['target_user_id']?.toString();
    final sender = _members.where((m) => m['user_id'].toString() == actorId)
        .map((m) => (m['profile']?['display_name'] ?? '').toString())
        .firstOrNull;
    final recipient = _members.where((m) => m['user_id'].toString() == targetId)
        .map((m) => (m['profile']?['display_name'] ?? '').toString())
        .firstOrNull;
    final allRecipients = payload['all_recipients'] == true;
    final animationUrl = isEntranceEvent
        ? payload['video_url']?.toString()
        : gift?['animation_url']?.toString();
    final imageUrl = isEntranceEvent
        ? payload['user_avatar']?.toString()
        : gift?['image_url']?.toString();
    final quantity = (payload['quantity'] as num?)?.toInt() ?? 1;
    final isLuckyWin = payload['is_lucky'] == true;
    final winMultiplier = (payload['win_multiplier'] as num?)?.toInt() ?? 0;
    final winAmount = (payload['win_amount'] as num?)?.toInt() ?? 0;
    // Match the web room's rolling lucky-win combo: only wins by this
    // sender in the 10 seconds leading up to this event belong to this chain.
    final eventAt = DateTime.tryParse(event['created_at']?.toString() ?? '');
    final luckyWins = _activity.where((item) {
      if (item['actor_id']?.toString() != actorId) return false;
      final itemAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
      if (eventAt == null || itemAt == null) return false;
      final age = eventAt.difference(itemAt).inMilliseconds;
      if (age < 0 || age > 10000) return false;
      final data = item['payload'] is Map
          ? Map<String, dynamic>.from(item['payload'] as Map)
          : <String, dynamic>{};
      return data['is_lucky'] == true && (data['win_amount'] as num? ?? 0) > 0;
    }).toList();
    final luckyTotal = luckyWins.fold<int>(0, (sum, item) {
      final data = item['payload'] is Map
          ? Map<String, dynamic>.from(item['payload'] as Map)
          : <String, dynamic>{};
      return sum + ((data['win_amount'] as num?)?.toInt() ?? 0);
    });
    final premiumVideoGift = isEntranceEvent || _isPremiumVideoGiftEvent(event);

    return Positioned.fill(
      // Celebrations are visual overlays only: microphone, chat and room
      // controls must remain interactive while a gift animation is playing.
      child: IgnorePointer(
        child: Material(
          color: Colors.black.withValues(alpha: .82),
          child: Stack(
            fit: StackFit.expand,
            children: [
            if (isLuckyWin)
              Positioned.fill(
                child: IgnorePointer(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Stack(
                      children: List.generate(14, (index) {
                        final left = constraints.maxWidth * (0.035 + index * 0.071);
                        return TweenAnimationBuilder<double>(
                          key: ValueKey('lucky-coin-$actorId-$index'),
                          tween: Tween(begin: -0.12, end: 1.12),
                          duration: Duration(milliseconds: 1700 + (index % 4) * 180),
                          curve: Curves.linear,
                          builder: (context, progress, child) => Positioned(
                            left: left,
                            top: constraints.maxHeight * progress,
                            child: Opacity(
                              opacity: (1 - (progress - 0.72).clamp(0.0, 0.28) / 0.28).clamp(0.0, 1.0).toDouble(),
                              child: Transform.rotate(
                                angle: progress * math.pi * 5,
                                child: child,
                              ),
                            ),
                          ),
                          child: Icon(
                            Icons.monetization_on_rounded,
                            size: 17 + (index % 3) * 4,
                            color: index.isEven
                                ? const Color(0xFFFFD76A)
                                : const Color(0xFFE8B84D),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            if (premiumVideoGift)
              Opacity(
                opacity: .72,
                child: _RoomGiftActivityArt(
                  animationUrl: animationUrl,
                  imageUrl: imageUrl,
                  audioEnabled: true,
                  looping: false,
                  onVideoCompleted: _finishGiftCelebration,
                ),
              ),
            if (premiumVideoGift)
              const ColoredBox(color: Color(0x66000000)),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: winMultiplier >= 20 ? 720 : 420),
              curve: Curves.easeOut,
              builder: (context, progress, child) => Transform.translate(
                offset: Offset(
                  winMultiplier >= 20
                      ? math.sin(progress * math.pi * 14) * (1 - progress) * 7
                      : 0,
                  0,
                ),
                child: child,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: .82, end: 1),
                  duration: const Duration(milliseconds: 420),
                  curve: Curves.easeOutBack,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 24, 22, 26),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xF249351C), Color(0xF217120D)],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: HamsatColors.gold, width: 1.5),
                      boxShadow: [
                        BoxShadow(
                          color: HamsatColors.gold.withValues(alpha: .28),
                          blurRadius: 34,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('HAMSAT · GIFT CELEBRATION',
                          style: TextStyle(color: HamsatColors.gold, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 18),
                        if (!premiumVideoGift)
                          SizedBox(
                            width: 190,
                            height: 190,
                            child: animationUrl?.isNotEmpty == true || imageUrl?.isNotEmpty == true
                                ? _RoomGiftActivityArt(animationUrl: animationUrl, imageUrl: imageUrl)
                                : Center(child: _giftFallbackArt(gift, size: 100)),
                          )
                        else
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 24),
                            child: Icon(Icons.workspace_premium_rounded,
                              color: HamsatColors.gold, size: 54),
                          ),
                        const SizedBox(height: 12),
                        Text((isEntranceEvent
                            ? (payload['entrance_name'] ?? 'دخولية فيديو')
                            : (gift?['name'] ?? payload['gift_name'] ?? 'هدية')).toString(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFFFE58A), fontSize: 22, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 10),
                        Text(
                          allRecipients
                              ? '${sender?.isNotEmpty == true ? sender : 'عضو'} أرسل هدية إلى جميع الجالسين على المايك'
                              : '${sender?.isNotEmpty == true ? sender : 'عضو'} أرسل هدية إلى ${recipient?.isNotEmpty == true ? recipient : 'عضو'}',
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(quantity > 1 ? '× $quantity' : 'هدية من القلب',
                          style: const TextStyle(color: HamsatColors.gold, fontSize: 16, fontWeight: FontWeight.w900)),
                        if (isLuckyWin && winMultiplier > 0 && winAmount > 0) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3A2A12),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: HamsatColors.gold, width: 1.4),
                              boxShadow: [
                                BoxShadow(
                                  color: HamsatColors.gold.withValues(alpha: .24),
                                  blurRadius: 18,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Text(
                                  winMultiplier >= 20 ? '🎉 جاكبوت! ×$winMultiplier' : '✨ حظ سعيد! ×$winMultiplier',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFFFE08A),
                                    fontSize: 19,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  '+$winAmount Coins',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (luckyWins.length > 1) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'مجموع أرباح سلسلة ${sender?.isNotEmpty == true ? sender : 'العضو'}: $luckyTotal Coins · ${luckyWins.length} فوز',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: Color(0xFFFFE58A), fontSize: 11, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _sendRoomEmoji(String emoji) async {
    if (_busy) return;
    try {
      await _client.rpc('send_room_emoji', params: {
        'p_room_id': widget.roomId,
        'p_emoji': emoji,
      });
    } catch (error) {
      // Match the original HAMSAT room: listeners can still send an emoji
      // into chat even when they are not seated on a microphone.
      if (error.toString().contains('مقاعد المايك')) {
        try {
          await _client.from('room_messages').insert({
            'room_id': widget.roomId,
            'user_id': _userId,
            'body': emoji,
          });
          await _loadRoomMessages();
          if (mounted) _notice('تم إرسال الإيموجي في الدردشة.');
          return;
        } catch (fallbackError) {
          if (mounted) _notice('تعذّر إرسال الإيموجي: $fallbackError');
          return;
        }
      }
      if (mounted) _notice(error.toString());
    }
  }

  Future<void> _announceToRoom() async {
    if (_userId != widget.ownerId) return;
    final controller = TextEditingController();
    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF1C140C),
        title: const Text('إعلان الغرفة', style: TextStyle(color: HamsatColors.gold)),
        content: TextField(
          controller: controller,
          maxLength: 160,
          maxLines: 3,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'اكتبي إعلاناً قصيراً'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('نشر')),
        ],
      ),
    );
    final text = message?.trim() ?? '';
    if (text.isEmpty) return;
    try {
      await _client.from('room_activity_events').insert({
        'room_id': widget.roomId,
        'actor_id': _userId,
        'event_type': 'system',
        'payload': {'message': text},
      });
      await _loadActivity();
    } catch (error) {
      if (mounted) _notice(error.toString());
    }
  }

  Future<String?> _askRoomPassword() async {
    final controller = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF24180F),
        title: const Text('الغرفة مقفلة',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          autofocus: true,
          obscureText: true,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'أدخلي كلمة مرور الغرفة'),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('دخول')),
        ],
      ),
    );
    controller.dispose();
    return password;
  }

  Future<Map<String, dynamic>> _roomControl(String action, [Map<String, dynamic> extra = const {}]) async {
    final response = await _client.functions.invoke('admin-room-moderation', body: {
      'action': action,
      'room_id': widget.roomId,
      ...extra,
    });
    final data = response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : <String, dynamic>{};
    if (response.status != 200 || data['success'] != true) {
      throw Exception(data['error'] ?? 'تعذّر تنفيذ الإجراء.');
    }
    return data;
  }

  Future<void> _refreshRoomAdminState() async {
    try {
      final data = await _roomControl('get_state');
      if (!mounted) return;
      setState(() {
        _roomLocked = data['is_locked'] == true;
        _canModerateRoomMembers = data['can_moderate_members'] == true;
        _canManageRoomSeats = data['can_manage_seats'] == true;
        _canManageRoomAccess = data['can_manage_access'] == true;
        _lockedSeatNos
          ..clear()
          ..addAll((data['locked_seats'] as List? ?? const []).map((v) => (v as num).toInt()));
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _canModerateRoomMembers = false;
        _canManageRoomSeats = false;
        _canManageRoomAccess = false;
      });
    }
  }

  Future<void> _openRoomAccessControls() async {
    if (!_canManageRoomAccess) return;
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        final controller = TextEditingController();
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) => AlertDialog(
            backgroundColor: const Color(0xFF24180F),
            title: const Text('قفل الغرفة وحمايتها',
              textDirection: TextDirection.rtl,
              style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_roomLocked ? 'الغرفة مقفلة حالياً. يمكنك فتحها أو تغيير كلمة المرور.' : 'يمكنك قفل الغرفة بكلمة مرور لا تقل عن 4 أحرف.',
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(color: Colors.white70)),
                if (!_roomLocked) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    obscureText: true,
                    maxLength: 64,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(hintText: 'كلمة المرور الجديدة'),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
              if (_roomLocked)
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, {'action': 'unlock_room'}),
                  child: const Text('فتح الغرفة'),
                )
              else
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, {'action': 'lock_room', 'password': controller.text}),
                  child: const Text('قفل الغرفة'),
                ),
            ],
          ),
        );
      },
    );
    if (result == null) return;
    try {
      await _roomControl(result['action'].toString(), {'password': result['password'] ?? ''});
      if (mounted) setState(() => _roomLocked = result['action'] == 'lock_room');
      if (mounted) _notice(_roomLocked ? 'تم قفل الغرفة بكلمة مرور.' : 'تم فتح الغرفة.');
    } catch (error) {
      if (mounted) _notice('تعذّر تحديث قفل الغرفة: $error');
    }
  }

  Future<void> _openSeatLockManager() async {
    if (!_canManageRoomSeats) return;
    try {
      final data = await _roomControl('list');
      final locked = (data['locked_seats'] as List? ?? const [])
          .map((value) => (value as num).toInt()).toSet();
      if (mounted) setState(() { _lockedSeatNos..clear()..addAll(locked); });
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF24180F),
        builder: (sheetContext) => StatefulBuilder(
          builder: (sheetContext, setSheetState) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                const Text('قفل وفتح المقاعد',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900, fontSize: 17)),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('المقعد الأول مخصص للمضيفة ولا يمكن قفله.',
                    textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 11)),
                ),
                for (int seatNo = 2; seatNo <= _roomSeatLimit; seatNo++)
                  SwitchListTile(
                    value: _lockedSeatNos.contains(seatNo),
                    activeThumbColor: HamsatColors.gold,
                    title: Text('المقعد $seatNo', style: const TextStyle(color: Colors.white)),
                    secondary: Icon(_lockedSeatNos.contains(seatNo) ? Icons.lock_rounded : Icons.lock_open_rounded,
                      color: HamsatColors.gold),
                    onChanged: (value) async {
                      try {
                        await _roomControl(value ? 'lock_seat' : 'unlock_seat', {'seat_no': seatNo});
                        if (!mounted) return;
                        setState(() {
                          if (value) { _lockedSeatNos.add(seatNo); } else { _lockedSeatNos.remove(seatNo); }
                        });
                        setSheetState(() {});
                      } catch (error) {
                        if (mounted) _notice('تعذّر تغيير حالة المقعد: $error');
                      }
                    },
                  ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) _notice('تعذّر تحميل المقاعد: $error');
    }
  }

  Future<void> _assignRoomModerator(
    String targetUserId, {
    List<String> initialPermissions = const ['moderate_members', 'manage_seats'],
  }) async {
    final selected = initialPermissions.toSet();
    final permissions = await showDialog<List<String>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF24180F),
          title: const Text('صلاحيات مشرف الغرفة',
            textDirection: TextDirection.rtl,
            style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in const [
                ('moderate_members', 'كتم وطرد وحظر الأعضاء'),
                ('manage_seats', 'قفل وفتح المقاعد'),
                ('manage_access', 'قفل الغرفة وتغيير كلمة المرور'),
              ])
                CheckboxListTile(
                  value: selected.contains(entry.$1),
                  activeColor: HamsatColors.gold,
                  checkColor: const Color(0xFF24180F),
                  title: Text(entry.$2, textDirection: TextDirection.rtl,
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
                  onChanged: (value) => setDialogState(() {
                    if (value == true) { selected.add(entry.$1); } else { selected.remove(entry.$1); }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
            FilledButton(
              onPressed: selected.isEmpty ? null : () => Navigator.pop(dialogContext, selected.toList()),
              child: const Text('حفظ الصلاحيات'),
            ),
          ],
        ),
      ),
    );
    if (permissions == null || permissions.isEmpty) return;
    try {
      await _roomControl('assign_moderator', {
        'participant_id': targetUserId,
        'permissions': permissions,
      });
      if (mounted) _notice('تم حفظ صلاحيات المشرف.');
    } catch (error) {
      if (mounted) _notice('تعذّر حفظ صلاحيات المشرف: $error');
    }
  }

  Future<void> _openModeratorsManager() async {
    if (_userId != widget.ownerId) return;
    try {
      final data = await _roomControl('list_moderators');
      final moderators = (data['moderators'] as List? ?? const [])
          .map((row) => Map<String, dynamic>.from(row as Map)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF24180F),
        isScrollControlled: true,
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(14),
            children: [
              const Text('مشرفو الغرفة',
                textAlign: TextAlign.center,
                style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900, fontSize: 17)),
              for (final moderator in moderators)
                ListTile(
                  title: Text((moderator['profile']?['display_name'] ?? 'مشرف').toString(),
                    style: const TextStyle(color: Colors.white)),
                  subtitle: Text((moderator['permissions'] as List? ?? const []).map((permission) =>
                    permission == 'manage_access' ? 'قفل الغرفة' :
                    permission == 'manage_seats' ? 'إدارة المقاعد' : 'إدارة الأعضاء').join(' • '),
                    style: const TextStyle(color: Colors.white54, fontSize: 10)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'تعديل الصلاحيات',
                        icon: const Icon(Icons.tune_rounded, color: HamsatColors.gold),
                        onPressed: () async {
                          final current = (moderator['permissions'] as List? ?? const [])
                              .map((value) => value.toString()).toList();
                          await _assignRoomModerator(moderator['user_id'].toString(), initialPermissions: current);
                          if (sheetContext.mounted) Navigator.pop(sheetContext);
                        },
                      ),
                      IconButton(
                        tooltip: 'إزالة المشرف',
                        icon: const Icon(Icons.person_remove_alt_1_rounded, color: Color(0xFFFF9999)),
                        onPressed: () async {
                          try {
                            await _roomControl('remove_moderator', {'participant_id': moderator['user_id']});
                            if (sheetContext.mounted) Navigator.pop(sheetContext);
                            if (mounted) _notice('تمت إزالة المشرف.');
                          } catch (error) {
                            if (mounted) _notice('تعذّرت إزالة المشرف: $error');
                          }
                        },
                      ),
                    ],
                  ),
                ),
              const Divider(color: Colors.white24),
              const Text('إضافة مشرف من الحاضرين',
                style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w700)),
              for (final member in _members.where((m) => m['user_id'] != widget.ownerId &&
                  !moderators.any((mod) => mod['user_id'] == m['user_id'])))
                ListTile(
                  title: Text((member['profile']?['display_name'] ?? 'عضو').toString(),
                    style: const TextStyle(color: Colors.white)),
                  trailing: IconButton(
                    tooltip: 'تعيين مشرف',
                    icon: const Icon(Icons.person_add_alt_1_rounded, color: HamsatColors.gold),
                    onPressed: () async {
                      await _assignRoomModerator(member['user_id'].toString());
                      if (sheetContext.mounted) Navigator.pop(sheetContext);
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted) _notice('تعذّر تحميل المشرفين: $error');
    }
  }

  Future<void> _openBannedMembers() async {
    if (!_canModerateRoomMembers) return;
    try {
      final data = await _roomControl('list_bans');
      final bans = (data['bans'] as List? ?? const [])
          .map((row) => Map<String, dynamic>.from(row as Map)).toList();
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: const Color(0xFF24180F),
        builder: (sheetContext) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(14),
            children: [
              const Text('الأعضاء المحظورون',
                textAlign: TextAlign.center,
                style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900, fontSize: 17)),
              if (bans.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('لا يوجد أعضاء محظورون.', textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white60)),
                ),
              for (final ban in bans)
                ListTile(
                  title: Text((ban['profile']?['display_name'] ?? 'عضو').toString(),
                    style: const TextStyle(color: Colors.white)),
                  subtitle: Text((ban['reason'] ?? 'بدون سبب').toString(),
                    style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  trailing: TextButton(
                    onPressed: () async {
                      try {
                        await _roomControl('unban', {'participant_id': ban['user_id']});
                        if (sheetContext.mounted) Navigator.pop(sheetContext);
                        if (mounted) _notice('تم إلغاء حظر العضو.');
                      } catch (error) {
                        if (mounted) _notice('تعذّر إلغاء الحظر: $error');
                      }
                    },
                    child: const Text('إلغاء الحظر'),
                  ),
                ),
            ],
          ),
        ),
      );
    } catch (error) {
      if (mounted) _notice('تعذّر تحميل قائمة الحظر: $error');
    }
  }

  Future<void> _renameRoom() async {
    if (_userId != widget.ownerId) return;
    final controller = TextEditingController(text: _roomTitle);
    final title = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF24180F),
        title: const Text('تغيير اسم الغرفة',
          textDirection: TextDirection.rtl,
          style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'اسم الغرفة'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('حفظ')),
        ],
      ),
    );
    final nextTitle = title?.trim() ?? '';
    controller.dispose();
    if (nextTitle.isEmpty || nextTitle == _roomTitle) return;
    if (nextTitle.length > 40) {
      _notice('اسم الغرفة يجب ألا يتجاوز 40 حرفاً.');
      return;
    }
    try {
      await _client.from('rooms').update({'title': nextTitle})
          .eq('id', widget.roomId).eq('owner_id', widget.ownerId);
      if (!mounted) return;
      setState(() => _roomTitle = nextTitle);
      _notice('تم تغيير اسم الغرفة.');
    } catch (error) {
      if (mounted) _notice('تعذّر تغيير اسم الغرفة: $error');
    }
  }

  Future<void> _inviteMember(String targetUserId) async {
    if (_userId != widget.ownerId || _busy) return;
    setState(() => _busy = true);
    try {
      await _client.rpc('invite_room_member_to_seat', params: {
        'p_room_id': widget.roomId,
        'p_target_user': targetUserId,
      });
      await _loadRoomPeople();
      if (mounted) _notice('تم إرسال دعوة المايك لمدة 30 ثانية.');
    } catch (error) {
      if (mounted) _notice(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _respondToInvite(String invitationId, bool accept) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await _client.rpc('respond_room_seat_invitation', params: {
        'p_invitation_id': invitationId,
        'p_accept': accept,
      });
      await _loadRoomPeople();
      if (accept) await _refreshPublishPermission();
      if (mounted) {
        final data = Map<String, dynamic>.from(result as Map);
        _notice(data['status'] == 'accepted'
          ? 'تم قبول الدعوة وحجز المقعد.'
          : data['status'] == 'declined'
            ? 'تم رفض الدعوة.'
            : (data['message'] ?? 'انتهت الدعوة.').toString());
      }
    } catch (error) {
      if (mounted) _notice(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Map<String, dynamic>> _getVoiceCredentials() async {
    final response = await _client.functions.invoke(
      'livekit-token',
      body: {'room_id': widget.roomId},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    if (response.status != 200 || data['url'] == null || data['token'] == null) {
      throw Exception(data['error'] ?? 'خادم الصوت لم يُرجع بيانات اتصال صالحة.');
    }
    return data;
  }

  Future<void> _reconnectAudio() async {
    if (_joining) return;
    if (mounted) setState(() {
      _joining = true;
      _connected = false;
      _error = null;
      _status = 'جارٍ إعادة الاتصال بالصوت...';
    });
    final previous = _voiceRoom;
    _voiceRoom = null;
    if (previous != null) {
      previous.removeListener(_onVoiceRoomChanged);
      try { await previous.disconnect(); } catch (_) {}
      try { await previous.dispose(); } catch (_) {}
    }
    try {
      await _connectAudio();
    } catch (error) {
      if (mounted) setState(() {
        _connected = false;
        _error = error.toString();
        _status = 'تعذّرت إعادة الاتصال بالصوت';
      });
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  Future<void> _connectAudio() async {
    // Listening does not require Android microphone permission. Ask only
    // when the server confirms that this participant may publish audio.
    final credentials = await _getVoiceCredentials();
    final hasPublishSeat = credentials['can_publish'] == true;
    final permission = hasPublishSeat
      ? await Permission.microphone.request()
      : PermissionStatus.granted;
    final microphoneAllowed = !hasPublishSeat || permission.isGranted;
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    try {
      await room.connect(
        credentials['url'].toString(),
        credentials['token'].toString(),
      );
      // The user may leave while LiveKit is still connecting. In that case
      // dispose the late connection instead of attaching it to a dead screen.
      if (!mounted || _roomCleanupStarted) {
        await room.disconnect();
        await room.dispose();
        return;
      }
      _voiceRoom = room;
      _speakerOn = AudioManager.instance.isSpeakerOutputPreferred;
      _canPublish = hasPublishSeat && microphoneAllowed;
      if (_canPublish) {
        await room.localParticipant!.setMicrophoneEnabled(true);
      }
      room.addListener(_onVoiceRoomChanged);
      if (mounted) setState(() {
        _connected = true;
        _muted = !_canPublish;
        _status = _canPublish
          ? 'اتصلتِ بالغرفة والميكروفون يعمل'
          : hasPublishSeat && !microphoneAllowed
            ? 'أنتِ متصلة كمستمعة. اسمحي باستخدام الميكروفون للتحدث.'
            : 'أنتِ مستمعة الآن. احجزي مقعداً للتحدث.';
      });
    } catch (_) {
      if (identical(_voiceRoom, room)) _voiceRoom = null;
      try { await room.disconnect(); } catch (_) {}
      try { await room.dispose(); } catch (_) {}
      rethrow;
    }
  }

  void _onVoiceRoomChanged() {
    final room = _voiceRoom;
    if (!mounted || _roomCleanupStarted || room == null) return;

    final connected = room.connectionState == ConnectionState.connected;
    if (_roomAudioMuted) {
      unawaited(_setRemoteAudioEnabled(false).catchError((_) {}));
    }
    if (_connected != connected) {
      setState(() {
        _connected = connected;
        if (!connected) {
          _status = room.connectionState == ConnectionState.reconnecting
              ? 'انقطع الاتصال مؤقتاً، جارٍ إعادة الاتصال...'
              : 'انقطع الاتصال بالغرفة. تحققي من الإنترنت وحاولي إعادة الاتصال.';
        } else {
          _status = _canPublish
              ? 'عاد الاتصال بالغرفة والميكروفون جاهز'
              : 'عاد الاتصال بالغرفة. أنتِ مستمعة الآن.';
        }
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _refreshPublishPermission() async {
    // A permission refresh must never reconnect LiveKit after room cleanup starts.
    if (!mounted || _roomCleanupStarted) return;
    // Realtime seat events must refresh the visible seat grid even while
    // LiveKit is connecting or a permission refresh is already in progress.
    if (_refreshingPublishPermission) {
      await _loadRoomPeople();
      return;
    }
    if (_voiceRoom == null || !_connected) {
      await _loadRoomPeople();
      return;
    }
    _refreshingPublishPermission = true;
    try {
      final credentials = await _getVoiceCredentials();
      if (!mounted || _roomCleanupStarted) return;
      final nextCanPublish = credentials['can_publish'] == true;
      if (nextCanPublish == _canPublish) {
        await _loadRoomPeople();
        return;
      }
      if (nextCanPublish) {
        final permission = await Permission.microphone.request();
        if (!mounted || _roomCleanupStarted) return;
        if (!permission.isGranted) {
          if (mounted) setState(() {
            _status = 'تم حجز صلاحية المايك، لكن يلزم السماح للهمسات باستخدام الميكروفون.';
          });
          return;
        }
      }
      final room = _voiceRoom;
      if (room == null || !mounted || _roomCleanupStarted) return;
      final wasMuted = _muted;
      var disconnectedForRefresh = false;
      try {
        await room.localParticipant!.setMicrophoneEnabled(false);
        if (!mounted || _roomCleanupStarted || !identical(_voiceRoom, room)) return;
        await room.disconnect();
        disconnectedForRefresh = true;
        if (!mounted || _roomCleanupStarted || !identical(_voiceRoom, room)) return;
        await room.connect(
          credentials['url'].toString(),
          credentials['token'].toString(),
        );
        if (!mounted || _roomCleanupStarted || !identical(_voiceRoom, room)) {
          await room.disconnect();
          return;
        }
        _canPublish = nextCanPublish;
        _muted = nextCanPublish ? wasMuted : true;
        if (_canPublish) {
          await room.localParticipant!.setMicrophoneEnabled(!wasMuted);
        }
        await _loadRoomPeople();
        if (mounted) setState(() {
          _status = _canPublish
            ? (_muted ? 'تم تفعيل صلاحية المايك، والميكروفون مكتوم' : 'تم تفعيل الميكروفون بعد حجز المقعد')
            : 'تم إيقاف الميكروفون. ما زلتِ تستمعين.';
        });
      } catch (error) {
        if (mounted) setState(() {
          if (disconnectedForRefresh) _connected = false;
          _status = 'تعذّر تحديث صلاحية المايك: $error';
        });
        rethrow;
      }
    } catch (error) {
      if (mounted) setState(() => _status = 'تعذّر تحديث صلاحية المايك: $error');
    } finally {
      _refreshingPublishPermission = false;
    }
  }

  Future<void> _reserveSeat(int seatNo) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final state = await _roomControl('get_state');
      final locked = (state['locked_seats'] as List? ?? const [])
          .map((value) => (value as num).toInt()).toSet();
      if (mounted) setState(() { _lockedSeatNos..clear()..addAll(locked); });
      if (locked.contains(seatNo)) {
        if (mounted) _notice('هذا المقعد مغلق من مضيفة الغرفة.');
        return;
      }
      final currentSeat = _seats.where((row) => row['user_id']?.toString() == _userId)
          .firstOrNull;
      final currentNo = (currentSeat?['seat_no'] as num?)?.toInt();
      if (currentNo != null && currentNo != seatNo) {
        final local = _voiceRoom?.localParticipant;
        if (local != null) {
          try { await local.setMicrophoneEnabled(false); } catch (_) {}
        }
      }
      // request_room_seat atomically moves this user's existing seat.
      await _client.rpc('request_room_seat', params: {
        'p_room_id': widget.roomId,
        'p_seat_no': seatNo,
      });
      await _loadRoomPeople();
      await _refreshPublishPermission();
      if (mounted) _notice('تم حجز المقعد');
    } catch (error) {
      if (mounted) _notice(error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leaveSeat() async {
    if (_busy) return;
    if (mounted) setState(() => _busy = true);
    try {
      final local = _voiceRoom?.localParticipant;
      if (local != null) {
        try { await local.setMicrophoneEnabled(false); } catch (_) {}
      }
      await _client.rpc('leave_room_seat', params: {'p_room_id': widget.roomId});
      if (mounted) setState(() {
        _canPublish = false;
        _muted = true;
        _status = 'نزلتِ من المايك. ما زلتِ تستمعين.';
      });
      await _loadRoomPeople();
      await _refreshPublishPermission();
    } catch (error) {
      if (mounted) _notice('تعذّر النزول من المايك: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showMySeatActions() async {
    if (_busy) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF24180F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text('إعدادات الميكروفون',
              style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
          ),
          ListTile(
            leading: const Icon(Icons.mic_off_rounded, color: HamsatColors.gold),
            title: const Text('كتم / تشغيل المايك', style: TextStyle(color: Colors.white)),
            onTap: () { Navigator.pop(sheetContext); _toggleMute(); },
          ),
          ListTile(
            leading: const Icon(Icons.exit_to_app_rounded, color: Color(0xFFFFB7A8)),
            title: const Text('نزول من المايك', style: TextStyle(color: Colors.white)),
            onTap: () { Navigator.pop(sheetContext); _leaveSeat(); },
          ),
        ]),
      ),
    );
  }

  Future<void> _toggleMute() async {
    final room = _voiceRoom;
    if (room == null || !_connected || !_canPublish) {
      _notice('احجزي مقعداً على المايك أولاً.');
      return;
    }
    try {
      final next = !_muted;
      await room.localParticipant!.setMicrophoneEnabled(!next);
      if (mounted) setState(() {
        _muted = next;
        _status = next ? 'الميكروفون مكتوم' : 'الميكروفون يعمل';
      });
    } catch (error) {
      if (mounted) _notice('تعذّر تغيير حالة الميكروفون: $error');
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _leaveRoom() async {
    if (_roomCleanupStarted) return;
    _roomCleanupStarted = true;
    _heartbeat?.cancel();
    // Explicitly release the microphone seat before removing room presence.
    try { await _client.rpc('leave_room_seat', params: {'p_room_id': widget.roomId}); } catch (_) {}
    final channel = _seatChannel;
    if (channel != null) await _client.removeChannel(channel);
    final activityChannel = _activityChannel;
    if (activityChannel != null) await _client.removeChannel(activityChannel);
    final inviteChannel = _inviteChannel;
    if (inviteChannel != null) await _client.removeChannel(inviteChannel);
    final chatChannel = _chatChannel;
    if (chatChannel != null) await _client.removeChannel(chatChannel);
    final bombChannel = _bombChannel;
    if (bombChannel != null) await _client.removeChannel(bombChannel);
    final room = _voiceRoom;
    if (room != null) {
      room.removeListener(_onVoiceRoomChanged);
      await room.disconnect();
      await room.dispose();
    }
    try {
      await _client.rpc('leave_room_presence', params: {'p_room_id': widget.roomId});
    } catch (_) {}
  }

  @override
  void dispose() {
    // UI-owned resources must always be released, even when _leaveRoom()
    // already started its asynchronous room cleanup.
    _heartbeat?.cancel();
    _giftCelebrationTimer?.cancel();
    _giftProjectileTimer?.cancel();
    _roomEmojiTimer?.cancel();
    _chatController.dispose();

    // Avoid duplicate leave RPCs, channel removal, and LiveKit disposal.
    if (!_roomCleanupStarted) {
      _roomCleanupStarted = true;
      final channel = _seatChannel;
      if (channel != null) _client.removeChannel(channel);
      final activityChannel = _activityChannel;
      if (activityChannel != null) _client.removeChannel(activityChannel);
      final inviteChannel = _inviteChannel;
      if (inviteChannel != null) _client.removeChannel(inviteChannel);
      final chatChannel = _chatChannel;
      if (chatChannel != null) _client.removeChannel(chatChannel);
      final bombChannel = _bombChannel;
      if (bombChannel != null) _client.removeChannel(bombChannel);
      final room = _voiceRoom;
      if (room != null) {
        room.removeListener(_onVoiceRoomChanged);
        room.disconnect();
        room.dispose();
      }
      unawaited(_client.rpc('leave_room_seat', params: {'p_room_id': widget.roomId}).catchError((_) {}));
      unawaited(_client.rpc('leave_room_presence', params: {'p_room_id': widget.roomId}).catchError((_) {}));
    }
    super.dispose();
  }

  static const Map<String, String> _roomEmojiAssets = {
    'hs01': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-37-10-808.png',
    'hs02': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-37-58-716.png',
    'hs03': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-38-38-611.png',
    'hs04': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-39-15-707.png',
    'hs05': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-40-20-219.png',
    'hs06': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-41-18-163.png',
    'hs07': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-42-05-295.png',
    'hs08': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-42-23-721.png',
    'hs11': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-43-20-435.png',
    'hs12': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-44-04-111.png',
    'hs13': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-44-50-343.png',
    'hs14': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-45-24-486.png',
    'hs15': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-48-10-336.png',
    'hs16': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-49-08-835.png',
    'hs17': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-49-48-655.png',
    'hs18': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-50-33-877.png',
    'hs19': 'assets/hamsat_catalog/emojis/Picsart_26-12-08_16-51-26-853.png',
  };

  Future<void> _openEmojiPicker() async {
    final emojiEntries = _roomEmojiAssets.entries.toList(growable: false);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF100802),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: 320,
            child: GridView.builder(
              itemCount: emojiEntries.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
              ),
              itemBuilder: (context, index) {
                final entry = emojiEntries[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _sendRoomEmoji(entry.key);
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C140C),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
                    ),
                    padding: const EdgeInsets.all(7),
                    child: Image.asset(
                      entry.value,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.broken_image_outlined,
                        color: HamsatColors.gold,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
  Future<void> _openRoomEvents() async {
    await _loadActivity();
    if (!mounted) return;
    final events = _activity.where((event) {
      final type = event['event_type']?.toString() ?? '';
      return type == 'system' || type == 'gift' ||
          type == 'user_video_entrance' || type == 'emoji';
    }).toList()
      ..sort((a, b) {
        final aDate = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime(2000);
        final bDate = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime(2000);
        return bDate.compareTo(aDate);
      });
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF160E07),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: HamsatColors.border),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 10),
                child: Text('فعاليات الغرفة',
                  style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w900)),
              ),
              const Divider(color: HamsatColors.border, height: 1),
              Expanded(
                child: events.isEmpty
                  ? const Center(child: Text('لا توجد فعاليات مسجلة حتى الآن.',
                      style: TextStyle(color: Colors.white60)))
                  : ListView.separated(
                      padding: const EdgeInsets.all(12),
                      itemCount: events.length,
                      separatorBuilder: (_, __) => const Divider(color: HamsatColors.border, height: 1),
                      itemBuilder: (context, index) {
                        final event = events[index];
                        final type = event['event_type']?.toString() ?? '';
                        final payload = event['payload'] is Map
                            ? Map<String, dynamic>.from(event['payload'] as Map)
                            : <String, dynamic>{};
                        final message = (payload['message'] ?? payload['gift_name'] ??
                            payload['name'] ?? payload['emoji'] ?? 'حدث في الغرفة').toString();
                        final title = switch (type) {
                          'system' => 'إعلان الغرفة',
                          'gift' => 'هدية',
                          'user_video_entrance' => 'دخول عضو',
                          'emoji' => 'إيموجي',
                          _ => 'فعالية',
                        };
                        final created = DateTime.tryParse(event['created_at']?.toString() ?? '');
                        final localTime = created?.toLocal();
                        final time = localTime == null ? '' :
                            '${localTime.hour.toString().padLeft(2, '0')}:${localTime.minute.toString().padLeft(2, '0')}';
                        return ListTile(
                          dense: true,
                          leading: const Icon(Icons.event_note_rounded, color: HamsatColors.gold),
                          title: Text(title, textDirection: TextDirection.rtl,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                          subtitle: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis,
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          trailing: Text(time, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                        );
                      },
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openRoomGames() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatColors.background,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * .92,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: HamsatRoomGamesScreen(
            roomId: widget.roomId,
            roomTitle: _roomTitle,
            ownerId: widget.ownerId,
          ),
        ),
      ),
    );
  }

  Future<void> _setRemoteAudioEnabled(bool enabled) async {
    final room = _voiceRoom;
    if (room == null) return;
    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.audioTrackPublications) {
        if (enabled) {
          await publication.enable();
        } else {
          await publication.disable();
        }
      }
    }
  }

  Future<void> _toggleRoomAudio() async {
    final room = _voiceRoom;
    if (room == null || !_connected) {
      _notice('الغرفة الصوتية غير متصلة حالياً.');
      return;
    }
    final nextMuted = !_roomAudioMuted;
    try {
      await _setRemoteAudioEnabled(!nextMuted);
      if (mounted) setState(() {
        _roomAudioMuted = nextMuted;
        _status = nextMuted ? 'تم كتم أصوات المشاركين على جهازك' : 'تم تشغيل أصوات المشاركين';
      });
    } catch (error) {
      if (mounted) _notice('تعذّر تغيير صوت الغرفة: $error');
    }
  }

  Future<void> _enableRoomAudio() async {
    final room = _voiceRoom;
    if (room == null || !_connected) {
      _notice('اتصلي بالغرفة أولاً لتفعيل الصوت.');
      return;
    }
    try {
      await room.startAudio();
      if (mounted) setState(() {
        _audioPlaybackEnabled = true;
        _status = 'تم تفعيل سماع المشاركين';
      });
    } catch (error) {
      if (mounted) _notice('تعذّر تفعيل سماع الآخرين: $error');
    }
  }

  Future<void> _toggleSpeakerOutput() async {
    final room = _voiceRoom;
    if (room == null || !_connected) return;
    final nextSpeaker = !_speakerOn;
    try {
      await AudioManager.instance.setSpeakerOutputPreferred(nextSpeaker);
      if (mounted) setState(() {
        _speakerOn = nextSpeaker;
        _status = nextSpeaker ? 'الصوت عبر مكبر الهاتف' : 'الصوت عبر سماعة الأذن';
      });
    } catch (error) {
      if (mounted) _notice('تعذّر تغيير مخرج الصوت: $error');
    }
  }

  Future<void> _openSeatCountPicker() async {
    if (_userId != widget.ownerId) return;
    final selected = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF24180F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: HamsatColors.border),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('عدد مقاعد المايك',
                textAlign: TextAlign.center,
                style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 12),
              for (final count in const [20, 30])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: _roomSeatLimit == count ? HamsatColors.gold : HamsatColors.border),
                    ),
                    tileColor: const Color(0xFF24180F),
                    title: Text('$count مقعداً',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    subtitle: count == 30 && !_is30MicsUnlocked
                        ? const Text('فتح لمرة واحدة مقابل 5,000,000 عملة',
                            textDirection: TextDirection.rtl,
                            style: TextStyle(color: HamsatColors.gold, fontSize: 11))
                        : null,
                    trailing: count == 30 && !_is30MicsUnlocked
                        ? const Icon(Icons.lock_rounded, color: HamsatColors.gold)
                        : Icon(_roomSeatLimit == count ? Icons.check_circle : Icons.circle_outlined,
                            color: HamsatColors.gold),
                    onTap: () => Navigator.pop(sheetContext, count),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    try {
      final result = await _client.rpc('set_room_seat_limit', params: {
        'p_room_id': widget.roomId,
        'p_seat_limit': selected,
      });
      await _loadRoomPeople();
      if (!mounted) return;
      final data = Map<String, dynamic>.from(result as Map);
      _notice(data['unlock_cost'] == 5000000
          ? 'تم فتح 30 مقعداً وخصم 5,000,000 عملة.'
          : 'تم تحديث عدد مقاعد الغرفة إلى $selected.');
    } catch (error) {
      if (mounted) _notice('تعذر تغيير عدد المقاعد: $error');
    }
  }

  Future<void> _openRoomBackground() async {
    if (_userId != widget.ownerId) return;
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatColors.background,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.of(sheetContext).size.height * .86,
        child: HamsatRoomBackgroundScreen(
          roomId: widget.roomId,
          ownerId: widget.ownerId,
        ),
      ),
    );
    if (changed == true) await _loadRoomBackground();
  }

  Widget _incomingSeatInviteBanner() {
    final invite = _incomingInvites.first;
    final profile = invite['profile'] as Map<String, dynamic>?;
    final inviterName = profile?['display_name']?.toString() ?? 'مضيفة الغرفة';
    final seatNo = (invite['seat_no'] as num?)?.toInt() ?? 0;
    final invitationId = invite['id'].toString();
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 3, 12, 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xEE24180F),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .55)),
      ),
      child: Row(
        textDirection: TextDirection.rtl,
        children: [
          const Icon(Icons.mic_external_on_rounded, color: HamsatColors.gold, size: 19),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '$inviterName دعتك إلى المايك ${seatNo > 0 ? 'رقم $seatNo' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'رفض الدعوة',
            onPressed: _busy ? null : () => _respondToInvite(invitationId, false),
            icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 19),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF170D05),
              minimumSize: const Size(56, 32),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            onPressed: _busy ? null : () => _respondToInvite(invitationId, true),
            child: const Text('قبول', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  Widget _roomHeader() {
    final attendees = _members.take(4).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 5),
      child: Row(
        textDirection: TextDirection.rtl,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: const Color(0xCC24180F),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .38)),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .2), blurRadius: 10)],
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 43, height: 43,
                      child: _roomCoverUrl?.isNotEmpty == true
                        ? Image.network(_roomCoverUrl!, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.meeting_room_rounded, color: HamsatColors.gold))
                        : const Icon(Icons.meeting_room_rounded, color: HamsatColors.gold),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_roomTitle, maxLines: 1, overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFFFE58A), fontSize: 13, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 3),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        Flexible(child: Text('ID ${_roomPublicId?.toString() ?? widget.roomId}',
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFFDCEBFF), fontSize: 9))),
                        InkWell(
                          onTap: () async {
                            await Clipboard.setData(ClipboardData(text: _roomPublicId?.toString() ?? widget.roomId));
                            if (mounted) _notice('تم نسخ رقم الغرفة');
                          },
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.copy_rounded, color: HamsatColors.gold, size: 12),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 3),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const HamsatSvgIcon(name: 'trophy', size: 12),
                        const SizedBox(width: 3),
                        Text('$_roomSupportTotal 🏆', style: const TextStyle(color: Colors.white70, fontSize: 8, fontWeight: FontWeight.w800)),
                      ]),
                      const SizedBox(height: 2),
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.people_alt_rounded, color: Color(0xFFDCEBFF), size: 11),
                        const SizedBox(width: 3),
                        Text('${_members.length} مستمع', style: const TextStyle(color: Color(0xFFDCEBFF), fontSize: 8, fontWeight: FontWeight.w700)),
                      ]),
                    ],
                  )),
                ]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 39, height: 39,
                decoration: BoxDecoration(
                  shape: BoxShape.circle, color: const Color(0xFF170D05),
                  border: Border.all(color: HamsatColors.gold.withValues(alpha: .75)),
                ),
                child: PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  tooltip: 'خيارات الغرفة',
                  icon: const Icon(Icons.power_settings_new_rounded, color: HamsatColors.gold, size: 21),
                  color: const Color(0xFF24180F),
                  onSelected: (value) async {
                    if (value == 'minimize') setState(() => _roomMinimized = true);
                    if (value == 'leave') {
                      await _leaveRoom();
                      if (mounted) Navigator.of(context).pop();
                    }
                    if (value == 'tools') await _openRoomTools();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'minimize', child: Text('تصغير الغرفة', style: TextStyle(color: Colors.white))),
                    PopupMenuItem(value: 'tools', child: Text('إعدادات الغرفة', style: TextStyle(color: Colors.white))),
                    PopupMenuItem(value: 'leave', child: Text('الخروج من الغرفة', style: TextStyle(color: Colors.white))),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Row(mainAxisSize: MainAxisSize.min, children: [
                for (final member in attendees)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: _profileAvatar(member['profile'] as Map<String, dynamic>?, radius: 10),
                  ),
                Container(
                  width: 25, height: 25, alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle, color: const Color(0xFF170D05),
                    border: Border.all(color: HamsatColors.gold.withValues(alpha: .6)),
                  ),
                  child: Text('${_members.length}', style: const TextStyle(color: HamsatColors.gold, fontSize: 9, fontWeight: FontWeight.w900)),
                ),
              ]),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roomAnnouncementTicker() {
    final latest = _activity.where((event) => event['event_type']?.toString() == 'system').toList();
    if (latest.isEmpty) return const SizedBox.shrink();
    final payload = latest.last['payload'] is Map ? Map<String, dynamic>.from(latest.last['payload'] as Map) : <String, dynamic>{};
    final message = payload['message']?.toString().trim() ?? '';
    if (message.isEmpty) return const SizedBox.shrink();
    return Container(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9), decoration: BoxDecoration(color: const Color(0xCC24180F), borderRadius: BorderRadius.circular(11), border: Border.all(color: HamsatColors.gold.withValues(alpha: .28))), child: Row(textDirection: TextDirection.rtl, children: [const Icon(Icons.campaign_rounded, color: HamsatColors.gold, size: 17), const SizedBox(width: 8), Expanded(child: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 11, fontWeight: FontWeight.w700)))]));
  }
  @override
  Widget build(BuildContext context) => PopScope(
    onPopInvokedWithResult: (didPop, result) async {
      if (didPop) return;
      await _leaveRoom();
      if (mounted) Navigator.of(context).pop();
    },
    child: Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: null,
      body: _roomMinimized
        ? Center(
            child: Card(
              color: const Color(0xFF1C140C),
              margin: const EdgeInsets.all(24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: HamsatColors.gold.withValues(alpha: .35)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.graphic_eq_rounded, color: HamsatColors.gold, size: 38),
                    const SizedBox(height: 10),
                    Text(widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    const Text('الغرفة والصوت ما زالا متصلين',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => setState(() => _roomMinimized = false),
                      icon: const Icon(Icons.open_in_full_rounded),
                      label: const Text('العودة إلى الغرفة'),
                    ),
                  ],
                ),
              ),
            ),
          )
        : Stack(
        key: _roomStageKey,
        children: [
          Positioned.fill(
            child: _roomBackgroundUrl != null && _roomBackgroundUrl!.isNotEmpty
                ? Image.network(
                    _roomBackgroundUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF170D05), Color(0xFF100802)],
                        ),
                      ),
                    ),
                  )
                : const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF170D05), Color(0xFF100802)],
                      ),
                    ),
                  ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x55000000),
                    Color(0x22000000),
                    Color(0xCC001329),
                  ],
                  stops: [0, .48, 1],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: IgnorePointer(child: _RoomAmbientGlow())),
          // Keep the room stage visible while joining. Previously the
          // loading branch replaced the entire room body while the bottom
          // dock remained visible, leaving users with icons on an empty screen.
          SafeArea(
            child: Column(
              children: [
                _roomHeader(),
                _roomAnnouncementTicker(),
                _roomDailyRewardCard(),
                if (_incomingInvites.isNotEmpty) _incomingSeatInviteBanner(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 2, 10, 4),
                    child: Column(
                      children: [
                        Expanded(
                          flex: 7,
                          child: Column(
                            children: [
                              Expanded(child: _roomSeatsGrid()),
                              const SizedBox(height: 3),
                              if (!_connected || _error != null) _roomStatus(),
                            ],
                          ),
                        ),
                        const SizedBox(height: 5),
                        Expanded(flex: 3, child: _compactRoomChat()),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 7,
            bottom: 10,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _roomFloatingAction(const HamsatSvgIcon(name: 'calendar', size: 21), 'الفعاليات', _openRoomEvents),
                const SizedBox(height: 7),
                _roomFloatingAction(const HamsatSvgIcon(name: 'trophy', size: 21), 'الألعاب', _openRoomGames),
              ],
            ),
          ),
          if (_activeGiftProjectile != null) _giftProjectileOverlay(),
          if (_activeGiftCelebration != null) _giftCelebrationOverlay(),
          if (_activeRoomEmoji != null) _roomEmojiOverlay(),
        ],
      ),
      bottomNavigationBar: _roomMinimized
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(7, 7, 7, 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF100802).withValues(alpha: .99),
                  border: Border(top: BorderSide(color: HamsatColors.gold.withValues(alpha: .34))),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 12, offset: const Offset(0, -3))],
                ),
                child: Row(
                  textDirection: TextDirection.rtl,
                  children: [
                    Expanded(
                      child: Center(
                        child: InkWell(
                          onTap: _giftCatalog.isEmpty ? null : _openGiftPicker,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            width: 54, height: 49,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                              ),
                              border: Border.all(color: const Color(0xFFFFF0C5), width: 1.5),
                              boxShadow: [BoxShadow(color: const Color(0xFFFFB300).withValues(alpha: .40), blurRadius: 10, spreadRadius: 1)],
                            ),
                            child: const HamsatSvgIcon(name: 'gift', size: 31),
                          ),
                        ),
                      ),
                    ),
                    _roomDockIcon(const Icon(Icons.emoji_emotions_outlined, color: HamsatColors.gold, size: 23), 'الإيموجي', _openEmojiPicker),
                    _roomDockIcon(_muted ? const Icon(Icons.mic_off_rounded, color: HamsatColors.gold, size: 23) : const HamsatSvgIcon(name: 'mic', size: 25), 'الميكروفون',
                      _connected && _canPublish ? _toggleMute : null),
                    _roomDockIcon(Icon(_roomAudioMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: HamsatColors.gold, size: 23), 'كتم صوت الغرفة',
                      _connected ? _toggleRoomAudio : null),
                    _roomDockIcon(const HamsatSvgIcon(name: 'settings', size: 25), 'إعدادات الغرفة', _openRoomTools),
                    _roomDockIcon(const HamsatSvgIcon(name: 'messages', size: 25), 'كتابة رسالة', _showRoomChatComposer),
                  ],
                ),
              ),
            ),
    ),
  );

  Future<void> _showRoomChatComposer() async {
    final controller = TextEditingController(text: _chatController.text);
    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF24180F),
        title: const Text('رسالة الغرفة', style: TextStyle(color: HamsatColors.gold)),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 1000,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'اكتبي رسالتك', hintStyle: TextStyle(color: Colors.white54)),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('إرسال')),
        ],
      ),
    );
    controller.dispose();
    if (message == null || message.trim().isEmpty) return;
    _chatController.text = message.trim();
    await _sendRoomMessage();
  }

  Widget _compactRoomChat() {
    final visibleMessages = _roomMessages;
    final visibleEvents = _filteredRoomActivity;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x22001A38),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0x663B75B8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .14)),
            ),
            child: Row(textDirection: TextDirection.rtl, children: [
              for (final tab in const [('all', 'الكل'), ('chat', 'محادثة'), ('gifts', 'هدايا'), ('notices', 'إشعارات')])
                Expanded(child: InkWell(
                  onTap: () => setState(() => _roomFeedTab = tab.$1),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                      border: Border(bottom: BorderSide(
                        color: _roomFeedTab == tab.$1 ? HamsatColors.gold : Colors.transparent,
                        width: 2,
                      )),
                    ),
                    child: Text(tab.$2, textAlign: TextAlign.center,
                      style: TextStyle(color: _roomFeedTab == tab.$1 ? HamsatColors.gold : Colors.white60,
                        fontSize: 10, fontWeight: FontWeight.w800)),
                  ),
                )),
            ]),
          ),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 5, bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0x88204D83),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
            ),
            child: const Row(
              textDirection: TextDirection.rtl,
              children: [
                Icon(Icons.push_pin_rounded, color: HamsatColors.gold, size: 13),
                SizedBox(width: 6),
                Expanded(child: Text(
                  'أهلاً بكم في همسات 🌟 يرجى احترام الجميع والمحافظة على أجواء ودّية داخل الغرفة.',
                  maxLines: 2, overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 9, fontWeight: FontWeight.w600),
                )),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              reverse: true,
              padding: EdgeInsets.zero,
              children: [
                if (_roomFeedTab == 'all' || _roomFeedTab == 'chat')
                  for (final message in visibleMessages.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${message['profile']?['display_name'] ?? 'عضو'}: ${message['body'] ?? ''}',
                        maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl,
                        style: const TextStyle(color: Color(0xFFDCEBFF), fontSize: 11),
                      ),
                    ),
                if (_roomFeedTab != 'chat')
                  for (final event in visibleEvents.reversed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        event['event_type'] == 'gift' ? '🎁 هدية جديدة في الغرفة'
                          : event['event_type'] == 'system' ? '📢 إعلان الغرفة'
                          : '✨ تفاعل جديد',
                        textDirection: TextDirection.rtl,
                        style: const TextStyle(color: HamsatColors.gold, fontSize: 10),
                      ),
                    ),
                if (visibleMessages.isEmpty && visibleEvents.isEmpty)
                  const Text('ابدئي الحديث مع أعضاء الغرفة', textDirection: TextDirection.rtl,
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomFloatingAction(Widget icon, String tooltip, VoidCallback action) => Container(
    width: 37, height: 37,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xCC251D13),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .6)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .25), blurRadius: 8)],
    ),
    child: IconButton(
      padding: EdgeInsets.zero,
      tooltip: tooltip,
      onPressed: action,
      icon: SizedBox(width: 21, height: 21, child: icon),
    ),
  );

  Widget _roomDockIcon(Widget icon, String tooltip, VoidCallback? action) => IconButton(
    tooltip: tooltip,
    visualDensity: VisualDensity.compact,
    onPressed: action,
    icon: Opacity(
      opacity: action == null ? .35 : 1,
      child: SizedBox(width: 25, height: 25, child: icon),
    ),
  );

  Widget _roomToolTile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    Color iconColor = HamsatColors.gold,
  }) => InkWell(
    borderRadius: BorderRadius.circular(14),
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 88),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF170D05), Color(0xFF031A35)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(height: 7),
          Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
        ],
      ),
    ),
  );

  Future<void> _openRoomTools() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF041C39),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: HamsatColors.border),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 42, height: 4,
                  decoration: BoxDecoration(color: HamsatColors.gold.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(8))),
                const SizedBox(height: 12),
                const Text('إعدادات وأدوات الغرفة',
                  style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: 1.08,
                  children: [
                    if (_userId == widget.ownerId)
                      _roomToolTile(icon: Icons.grid_view_rounded, title: 'تنسيق المقاعد',
                        onTap: () { Navigator.pop(sheetContext); _openSeatLayoutPicker(); }),
                    if (_userId == widget.ownerId)
                      _roomToolTile(icon: Icons.edit_rounded, title: 'اسم الغرفة',
                        onTap: () { Navigator.pop(sheetContext); _renameRoom(); }),
                    if (_userId == widget.ownerId)
                      _roomToolTile(icon: Icons.wallpaper_rounded, title: 'الخلفية والغلاف',
                        onTap: () { Navigator.pop(sheetContext); _openRoomBackground(); }),
                    if (_canManageRoomAccess)
                      _roomToolTile(icon: _roomLocked ? Icons.lock_open_rounded : Icons.lock_rounded,
                        title: _roomLocked ? 'فتح الغرفة' : 'قفل الغرفة',
                        onTap: () { Navigator.pop(sheetContext); _openRoomAccessControls(); }),
                    if (_canManageRoomSeats)
                      _roomToolTile(icon: Icons.event_seat_rounded, title: 'قفل المقاعد',
                        onTap: () { Navigator.pop(sheetContext); _openSeatLockManager(); }),
                    if (_userId == widget.ownerId)
                      _roomToolTile(icon: Icons.admin_panel_settings_rounded, title: 'المشرفون',
                        onTap: () { Navigator.pop(sheetContext); _openModeratorsManager(); }),
                    if (_canModerateRoomMembers)
                      _roomToolTile(icon: Icons.block_rounded, title: 'الأعضاء المحظورون',
                        iconColor: const Color(0xFFFF9999),
                        onTap: () { Navigator.pop(sheetContext); _openBannedMembers(); }),
                    if (_userId == widget.ownerId)
                      _roomToolTile(icon: Icons.campaign_rounded, title: 'إعلان الغرفة',
                        onTap: () { Navigator.pop(sheetContext); _announceToRoom(); }),
                    _roomToolTile(icon: Icons.sports_esports_rounded, title: 'ألعاب الغرفة',
                      onTap: () { Navigator.pop(sheetContext); _openRoomGames(); }),
                    _roomToolTile(icon: Icons.storefront_rounded, title: 'المتجر',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => const HamsatShopScreen()));
                      }),
                    _roomToolTile(icon: Icons.people_alt_rounded, title: 'الحاضرون ${_members.length}',
                      onTap: () { Navigator.pop(sheetContext); _openMembersSheet(); }),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openSeatLayoutPicker() async {
    var shape = _seatShape;
    var columns = _seatColumns;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF24180F),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: HamsatColors.border),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, updateSheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('شكل المايكات وترتيبها', textAlign: TextAlign.center,
                style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w900)),
              const SizedBox(height: 14),
              const Text('شكل المقعد', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white70)),
              Wrap(spacing: 8, children: [
                ChoiceChip(label: const Text('دائري'), selected: shape == 'circle', onSelected: (_) => updateSheet(() => shape = 'circle')),
                ChoiceChip(label: const Text('مربع'), selected: shape == 'square', onSelected: (_) => updateSheet(() => shape = 'square')),
              ]),
              const SizedBox(height: 10),
              const Text('عدد الأعمدة', textDirection: TextDirection.rtl, style: TextStyle(color: Colors.white70)),
              Wrap(spacing: 8, children: [
                for (final count in [5, 6])
                  ChoiceChip(label: Text('$count'), selected: columns == count, onSelected: (_) => updateSheet(() => columns = count)),
              ]),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  try {
                    await _client.from('rooms').update({
                      'seat_shape': shape,
                      'seat_columns': columns,
                    }).eq('id', widget.roomId).eq('owner_id', _userId!);
                    if (!mounted) return;
                    setState(() { _seatShape = shape; _seatColumns = columns; });
                    Navigator.pop(sheetContext);
                    _notice('تم حفظ ترتيب المقاعد لهذه الغرفة.');
                  } catch (error) {
                    if (mounted) _notice('تعذّر حفظ ترتيب المقاعد: $error');
                  }
                },
                child: const Text('اعتماد ترتيب المقاعد'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Future<bool> _moderateRoomMember(String action, String targetUserId) async {
    final isKick = action == 'kick';
    final isBan = action == 'ban';
    final label = isKick ? 'طرد العضو' : isBan ? 'حظر العضو من الغرفة' : action == 'mute' ? 'كتم مايك العضو' : 'إلغاء كتم المايك';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF24180F),
        title: Text('$label؟',
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
        content: Text(isKick
            ? 'سيتم فصله عن الصوت وإزالته من حضور الغرفة والمقعد.'
            : isBan
                ? 'سيتم فصله ومنعه من دخول هذه الغرفة حتى تلغي المضيفة الحظر.'
                : 'سيتم تطبيق الإجراء على مايك العضو داخل هذه الغرفة.',
          textDirection: TextDirection.rtl, style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: isKick || isBan ? const Color(0xFF9B3030) : HamsatColors.gold),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isKick ? 'تأكيد الطرد' : isBan ? 'تأكيد الحظر' : 'تأكيد'),
          ),
        ],
      ),
    );
    if (confirmed != true) return false;
    try {
      final response = await _client.functions.invoke(
        'admin-room-moderation',
        body: {
          'action': action,
          'room_id': widget.roomId,
          'participant_id': targetUserId,
          'reason': isKick ? 'طرد من مضيفة الغرفة' : isBan ? 'حظر من مضيفة الغرفة' : action == 'mute' ? 'كتم من مضيفة الغرفة' : 'إلغاء كتم من مضيفة الغرفة',
        },
      );
      final data = response.data is Map ? Map<String, dynamic>.from(response.data as Map) : <String, dynamic>{};
      if (response.status != 200 || data['success'] != true) {
        throw Exception(data['error'] ?? 'تعذّر تنفيذ الإجراء.');
      }
      if (mounted) {
        final warning = data['warning']?.toString();
        _notice(warning?.isNotEmpty == true ? warning! :
          isKick ? 'تم طرد العضو من الغرفة.' :
          isBan ? 'تم حظر العضو من الغرفة.' :
          action == 'mute' ? 'تم كتم مايك العضو.' : 'تم إلغاء كتم المايك.');
      }
      if (isKick || isBan) await _loadRoomPeople();
      return true;
    } catch (error) {
      if (mounted) _notice('تعذّر تنفيذ الإجراء: $error');
      return false;
    }
  }

  Future<void> _openMembersSheet() async {
    Map<String, bool> mutedMembers = {};
    try {
      final rows = await _client.from('room_participant_mutes')
          .select('user_id,muted').eq('room_id', widget.roomId);
      for (final row in rows) {
        mutedMembers[row['user_id'].toString()] = row['muted'] == true;
      }
    } catch (_) {}
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF24180F),
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, updateSheet) => SafeArea(
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .72,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text('الحاضرون في الغرفة (${_members.length})',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900, fontSize: 16)),
                for (final member in _members)
                  ListTile(
                    leading: _profileAvatar(member['profile'] as Map<String, dynamic>?, radius: 18),
                    title: Text((member['profile']?['display_name'] ?? 'عضو').toString(),
                      style: const TextStyle(color: Colors.white)),
                    subtitle: Text(
                      '${_seats.any((seat) => seat['user_id'] == member['user_id']) ? 'على المايك' : 'مستمع'}${mutedMembers[member['user_id'].toString()] == true ? ' • مكتوم' : ''}',
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    trailing: _userId == widget.ownerId &&
                            member['user_id'] != widget.ownerId && _canModerateRoomMembers
                        ? PopupMenuButton<String>(
                            color: const Color(0xFF24180F),
                            icon: const Icon(Icons.more_vert_rounded, color: HamsatColors.gold),
                            onSelected: (action) async {
                              final ok = await _moderateRoomMember(action, member['user_id'].toString());
                              if (!ok || !sheetContext.mounted) return;
                              if (action == 'kick') {
                                updateSheet(() => mutedMembers.remove(member['user_id'].toString()));
                              } else {
                                updateSheet(() => mutedMembers[member['user_id'].toString()] = action == 'mute');
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: mutedMembers[member['user_id'].toString()] == true ? 'unmute' : 'mute',
                                child: Text(mutedMembers[member['user_id'].toString()] == true ? 'إلغاء كتم المايك' : 'كتم المايك',
                                  style: const TextStyle(color: Colors.white)),
                              ),
                              const PopupMenuItem(
                                value: 'kick',
                                child: Text('طرد من الغرفة', style: TextStyle(color: Color(0xFFFF9999))),
                              ),
                              const PopupMenuItem(
                                value: 'ban',
                                child: Text('حظر من الغرفة', style: TextStyle(color: Color(0xFFFF7777))),
                              ),
                            ],
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _roomDockButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    String? iconName,
    bool featured = false,
  }) => SizedBox(
    width: 66,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          decoration: BoxDecoration(
            gradient: featured && onPressed != null
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFF3B73F), Color(0xFFC88A1E)],
                  )
                : null,
            color: featured || onPressed == null ? null : const Color(0xFF1C140C),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: featured && onPressed != null
                  ? const Color(0xFFE9BD58)
                  : HamsatColors.gold.withValues(alpha: .25),
            ),
            boxShadow: featured && onPressed != null
                ? [BoxShadow(color: const Color(0xFFC88A1E).withValues(alpha: .22), blurRadius: 9)]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconName == null
                  ? Icon(icon,
                      color: onPressed == null
                          ? Colors.white30
                          : featured ? const Color(0xFF1B1308) : HamsatColors.gold,
                      size: 18)
                  : Opacity(
                      opacity: onPressed == null ? .35 : 1,
                      child: HamsatSvgIcon(name: iconName, size: 27),
                    ),
              const SizedBox(height: 2),
              Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: onPressed == null
                      ? Colors.white30
                      : featured ? const Color(0xFF1B1308) : const Color(0xFFDCEBFF),
                  fontSize: 8, fontWeight: FontWeight.w800,
                )),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _roomSection({required String title, required IconData icon, required List<Widget> children}) => Container(
    margin: const EdgeInsets.only(top: 8),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xF00B3970), Color(0xF0001329)],
      ),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .25)),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 10, offset: const Offset(0, 3))],
    ),
    child: Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(initiallyExpanded: false, dense: true,
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        iconColor: HamsatColors.gold, collapsedIconColor: HamsatColors.gold,
        leading: Icon(icon, color: HamsatColors.gold, size: 20),
        title: Text(title, textDirection: TextDirection.rtl,
          style: const TextStyle(color: Color(0xFFFFFFFF), fontWeight: FontWeight.w800, fontSize: 13)),
        children: children)));

  Widget _roomSeatsGrid() {
    // Render all configured seats (20 standard, 30 when the existing upgrade is unlocked).
    // Seat 1 remains the host seat; database numbering and per-seat permissions are unchanged.
    final seatCount = normalizedRoomSeatCount(_roomSeatLimit);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: GridView.builder(
        // Fixed compact row height keeps all 20 seats visible without clipping.
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: normalizedRoomSeatColumns(_seatColumns),
          mainAxisSpacing: 5,
          crossAxisSpacing: 4,
          mainAxisExtent: _roomSeatLimit > 12 ? 70 : 92,
        ),
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(2, 5, 2, 3),
        itemCount: seatCount,
        itemBuilder: (context, index) =>
            _roomSeatTile(index + 1, hostSeat: index == 0),
      ),
    );
  }

  Widget _profileAvatar(Map<String, dynamic>? profile, {double radius = 20}) {
    final avatarUrl = profile?['avatar_url']?.toString();
    final frameUrl = profile?['profile_frame_url']?.toString();
    final size = (radius + 6) * 2;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: const Color(0xFF170D05),
            backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                ? NetworkImage(avatarUrl)
                : null,
            child: avatarUrl == null || avatarUrl.isEmpty
                ? Icon(Icons.person, size: radius, color: HamsatColors.gold)
                : null,
          ),
          if (frameUrl != null && frameUrl.isNotEmpty)
            _AnimatedFrameOverlay(imageUrl: frameUrl, size: size),
        ],
      ),
    );
  }

  void _openSeatProfile(Map<String, dynamic>? profile, String userId) {
    if (profile == null || userId.isEmpty || userId == _userId) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => HamsatPublicProfileScreen(profile: {
        ...profile,
        'id': userId,
      }),
    ));
  }

  Widget _roomSeatTile(int number, {bool hostSeat = false}) {
    final matching = _seats.where((seat) => seat['seat_no'] == number).toList();
    final seat = matching.isEmpty ? null : matching.first;
    final hostMatches = hostSeat
        ? _members.where((member) => member['user_id'] == widget.ownerId).toList()
        : <Map<String, dynamic>>[];
    final hostProfile = hostMatches.isEmpty
        ? null
        : hostMatches.first['profile'] as Map<String, dynamic>?;
    final profile = seat?['profile'] as Map<String, dynamic>? ?? hostProfile;
    final occupied = seat != null || hostSeat;
    final seatLocked = _lockedSeatNos.contains(number);
    final mine = seat?['user_id'] == _userId || (hostSeat && _userId == widget.ownerId);
    final avatarUrl = profile?['avatar_url']?.toString();
    final frameUrl = profile?['profile_frame_url']?.toString();
    final charisma = (profile?['charisma_level'] as num?)?.toInt() ?? 0;
    final participantId = seat?['user_id']?.toString() ?? (hostSeat ? widget.ownerId : '');
    final isSpeaking = participantId == _userId
        ? (_voiceRoom?.localParticipant?.isSpeaking ?? false)
        : (_voiceRoom?.remoteParticipants.values.any((participant) => participant.identity == participantId && participant.isSpeaking) ?? false);
    final compactSeats = _roomSeatLimit > 12;
    final ringSize = compactSeats ? (hostSeat ? 44.0 : 40.0) : (hostSeat ? 65.0 : 61.0);
    final avatarSize = compactSeats ? (hostSeat ? 36.0 : 32.0) : (hostSeat ? 55.0 : 51.0);

    return InkWell(
      key: _seatTileKeys.putIfAbsent(number, () => GlobalKey()),
      borderRadius: BorderRadius.circular(14),
      onTap: _busy
          ? null
          : seatLocked && !hostSeat
              ? () => _notice('هذا المقعد مغلق من مضيفة الغرفة.')
              : !occupied && !hostSeat
                  ? () => _reserveSeat(number)
              : mine
                  ? (seat == null ? () => _reserveSeat(number) : _showMySeatActions)
                  : () => _openSeatProfile(profile, hostSeat ? widget.ownerId : (seat?['user_id']?.toString() ?? '')),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: ringSize + 8,
              height: ringSize + 8,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  if (isSpeaking)
                    _SpeakingSeatAura(size: ringSize + 8),
                  if (seatLocked)
                    const Positioned(
                      top: -1,
                      right: -1,
                      child: Icon(Icons.lock_rounded, size: 15, color: HamsatColors.gold),
                    ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 560),
                    switchInCurve: Curves.easeOutBack,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: .68, end: 1).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Container(
                    key: ValueKey<String>(participantId.isEmpty ? 'empty-$number' : participantId),
                    width: ringSize,
                    height: ringSize,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      // Keep the seats visually floating over the room artwork.
                      // The member's equipped profile frame remains rendered above the avatar.
                      shape: _seatShape == 'square' ? BoxShape.rectangle : BoxShape.circle,
                      borderRadius: _seatShape == 'square' ? BorderRadius.circular(13) : null,
                      color: Colors.transparent,
                      boxShadow: isSpeaking
                          ? [
                              BoxShadow(
                                color: const Color(0xFF73F2B0).withValues(alpha: .58),
                                blurRadius: 18,
                                spreadRadius: 2,
                              ),
                            ]
                          : const [],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: BoxDecoration(
                            shape: _seatShape == 'square' ? BoxShape.rectangle : BoxShape.circle,
                            borderRadius: _seatShape == 'square' ? BorderRadius.circular(10) : null,
                            color: const Color(0xFF170D05),
                            image: avatarUrl != null && avatarUrl.isNotEmpty
                                ? DecorationImage(image: NetworkImage(avatarUrl), fit: BoxFit.cover)
                                : null,
                          ),
                          alignment: Alignment.center,
                          child: avatarUrl == null || avatarUrl.isEmpty
                              ? HamsatSvgIcon(
                                  name: hostSeat ? 'crown' : 'chair',
                                  size: hostSeat ? 25 : 23,
                                )
                              : null,
                        ),
                        if (frameUrl != null && frameUrl.isNotEmpty)
                          _AnimatedFrameOverlay(
                            imageUrl: frameUrl,
                            size: ringSize + 5,
                            intense: hostSeat || isSpeaking,
                          ),
                      ],
                    ),
                    ),
                  ),
                  if (mine)
                    Positioned(
                      right: -2,
                      bottom: 0,
                      child: Container(
                        width: 19,
                        height: 19,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0DFB5),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFF171719), width: 2),
                        ),
                        child: const HamsatSvgIcon(name: 'mic', size: 12),
                      ),
                    ),
                ],
              ),
            ),
            if (isSpeaking)
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: _SpeakingBars(),
              ),
            const SizedBox(height: 3),
            Text(
              profile != null
                  ? (profile['display_name'] ?? 'عضو').toString()
                  : hostSeat
                      ? 'المضيف'
                      : '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: hostSeat ? const Color(0xFFFFE58A) : const Color(0xFFEAF2FF),
                fontSize: hostSeat ? 10 : 9,
                height: 1.25,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (seat != null || (hostSeat && profile != null))
              Text('كاريزما $charisma', maxLines: 1,
                style: const TextStyle(color: Color(0xFFD9C18A), fontSize: 8, fontWeight: FontWeight.w600))
            else
              Text('$number', maxLines: 1,
                style: const TextStyle(color: Color(0xFFFFE58A), fontSize: 10, fontWeight: FontWeight.w900)),
          ],
        ),
      ),
    );
  }

  Widget _roomStatus() => Container(
    margin: const EdgeInsets.only(top: 2),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
    decoration: BoxDecoration(
      color: const Color(0xAA100D08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .16)),
    ),
    child: Row(
      textDirection: TextDirection.rtl,
      children: [
        Icon(
          _connected ? Icons.graphic_eq_rounded : Icons.wifi_off_rounded,
          size: 16,
          color: _connected ? const Color(0xFF9AD9B2) : HamsatColors.gold,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            _error == null ? _status : '$_status · $_error',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textDirection: TextDirection.rtl,
            style: const TextStyle(color: Color(0xFFDCEBFF), fontSize: 10),
          ),
        ),
        if (!_connected)
          TextButton(
            onPressed: _joining ? null : _reconnectAudio,
            style: TextButton.styleFrom(
              foregroundColor: HamsatColors.gold,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('إعادة الاتصال', style: TextStyle(fontSize: 10)),
          ),
      ],
    ),
  );
}


class _RoomGiftActivityArt extends StatefulWidget {
  const _RoomGiftActivityArt({
    this.animationUrl,
    this.imageUrl,
    this.audioEnabled = false,
    this.looping = true,
    this.onVideoCompleted,
  });

  final String? animationUrl;
  final String? imageUrl;
  final bool audioEnabled;
  final bool looping;
  final VoidCallback? onVideoCompleted;

  @override
  State<_RoomGiftActivityArt> createState() => _RoomGiftActivityArtState();
}

class _RoomGiftActivityArtState extends State<_RoomGiftActivityArt> {
  VideoPlayerController? _controller;
  bool _completionReported = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  @override
  void didUpdateWidget(covariant _RoomGiftActivityArt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animationUrl != widget.animationUrl ||
        oldWidget.audioEnabled != widget.audioEnabled ||
        oldWidget.looping != widget.looping) {
      _disposeVideo();
      _completionReported = false;
      _initVideo();
    }
  }

  void _initVideo() {
    final url = widget.animationUrl?.trim() ?? '';
    if (!url.startsWith('https://') ||
        !RegExp(r'\.(mp4|webm|mov)(?:[?#]|$)', caseSensitive: false).hasMatch(url)) {
      return;
    }
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted || _controller != controller) return;
      controller.setLooping(widget.looping);
      controller.setVolume(widget.audioEnabled ? 1 : 0);
      controller.addListener(_checkVideoCompletion);
      controller.play();
      setState(() {});
    }).catchError((_) {});
  }

  void _checkVideoCompletion() {
    final controller = _controller;
    if (_completionReported || controller == null ||
        !controller.value.isInitialized || controller.value.isPlaying ||
        controller.value.duration == Duration.zero ||
        controller.value.position < controller.value.duration) return;
    _completionReported = true;
    widget.onVideoCompleted?.call();
  }

  void _disposeVideo() {
    final controller = _controller;
    _controller = null;
    controller?.dispose();
  }

  @override
  void dispose() {
    _disposeVideo();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller != null && controller.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: controller.value.size.width,
            height: controller.value.size.height,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }
    final url = widget.imageUrl?.trim().isNotEmpty == true
        ? widget.imageUrl!.trim()
        : widget.animationUrl?.trim() ?? '';
    if (url.startsWith('https://') &&
        !RegExp(r'\.(mp4|webm|mov)(?:[?#]|$)', caseSensitive: false).hasMatch(url)) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(url, fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Center(child: Text('🎁', style: TextStyle(fontSize: 24)))),
      );
    }
    return const Center(child: Text('🎁', style: TextStyle(fontSize: 24)));
  }
}


class _RoomAmbientGlow extends StatefulWidget {
  const _RoomAmbientGlow();

  @override
  State<_RoomAmbientGlow> createState() => _RoomAmbientGlowState();
}

class _RoomAmbientGlowState extends State<_RoomAmbientGlow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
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
      final phase = _controller.value * math.pi * 2;
      final opacity = .045 + ((math.sin(phase) + 1) / 2) * .055;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(
              -.72 + math.sin(phase) * .18,
              -.68 + math.cos(phase) * .12,
            ),
            radius: 1.05,
            colors: [
              const Color(0xFFFFD36A).withValues(alpha: opacity),
              const Color(0xFFB98224).withValues(alpha: opacity * .22),
              Colors.transparent,
            ],
            stops: const [0, .34, 1],
          ),
        ),
      );
    },
  );
}

class _SpeakingSeatAura extends StatefulWidget {
  const _SpeakingSeatAura({required this.size});
  final double size;

  @override
  State<_SpeakingSeatAura> createState() => _SpeakingSeatAuraState();
}

class _SpeakingSeatAuraState extends State<_SpeakingSeatAura>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final pulse = Curves.easeInOut.transform(_controller.value);
      return Container(
        width: widget.size * (0.91 + pulse * .09),
        height: widget.size * (0.91 + pulse * .09),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFF73F2B0).withValues(alpha: .42 + pulse * .55),
            width: 1.2 + pulse * 1.8,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF43E6A0).withValues(alpha: .20 + pulse * .36),
              blurRadius: 8 + pulse * 17,
              spreadRadius: 1 + pulse * 3,
            ),
          ],
        ),
      );
    },
  );
}

class _SpeakingBars extends StatefulWidget {
  const _SpeakingBars();

  @override
  State<_SpeakingBars> createState() => _SpeakingBarsState();
}

class _SpeakingBarsState extends State<_SpeakingBars>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 540),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => SizedBox(
      width: 22,
      height: 14,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: List.generate(4, (index) {
          final wave = math.sin((_controller.value * math.pi * 2) + index * .9).abs();
          return Container(
            width: 3,
            height: 4 + wave * 9,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: const Color(0xFF73F2B0),
              borderRadius: BorderRadius.circular(3),
              boxShadow: const [
                BoxShadow(color: Color(0x6673F2B0), blurRadius: 4),
              ],
            ),
          );
        }),
      ),
    ),
  );
}

class _AnimatedFrameOverlay extends StatefulWidget {
  const _AnimatedFrameOverlay({
    required this.imageUrl,
    required this.size,
    this.intense = false,
  });

  final String imageUrl;
  final double size;
  final bool intense;

  @override
  State<_AnimatedFrameOverlay> createState() => _AnimatedFrameOverlayState();
}

class _AnimatedFrameOverlayState extends State<_AnimatedFrameOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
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
      final wave = (math.sin(_controller.value * math.pi * 2) + 1) / 2;
      return Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: widget.size * .94,
            height: widget.size * .94,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFD66B).withValues(
                    alpha: (widget.intense ? .24 : .10) + wave * (widget.intense ? .38 : .20),
                  ),
                  blurRadius: (widget.intense ? 10 : 5) + wave * 10,
                  spreadRadius: wave * (widget.intense ? 4 : 2),
                ),
              ],
            ),
          ),
          Transform.rotate(
            angle: _controller.value * math.pi * 2,
            child: Container(
              width: widget.size * .91,
              height: widget.size * .91,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFFFFE7A0).withValues(alpha: .20 + wave * .62),
                  width: widget.intense ? 1.8 : 1.1,
                ),
                gradient: SweepGradient(
                  colors: [
                    Colors.transparent,
                    const Color(0xFFFFE7A0).withValues(alpha: .75),
                    const Color(0xFF65C9A8).withValues(alpha: .42),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          child!,
        ],
      );
    },
    child: Image.network(
      widget.imageUrl,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    ),
  );
}

class _HamsatGiftCannonPainter extends CustomPainter {
  const _HamsatGiftCannonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFEFA8), Color(0xFFE7A927), Color(0xFF9B5B12)],
      ).createShader(Offset.zero & size);
    final teal = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF4FAE9B), Color(0xFF245C52), Color(0xFF170D05)],
      ).createShader(Offset.zero & size);
    final goldStroke = Paint()
      ..color = const Color(0xFFFFE49A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final wheelPaint = Paint()..color = const Color(0xFF24180F);
    for (final center in [
      Offset(size.width * .30, size.height * .72),
      Offset(size.width * .72, size.height * .72),
    ]) {
      canvas.drawCircle(center, size.height * .23, gold);
      canvas.drawCircle(center, size.height * .18, wheelPaint);
      canvas.drawCircle(center, size.height * .18, goldStroke);
      canvas.drawCircle(center, size.height * .055, gold);
    }
    final barrel = Path()
      ..moveTo(size.width * .10, size.height * .26)
      ..lineTo(size.width * .78, size.height * .17)
      ..quadraticBezierTo(size.width * .91, size.height * .20, size.width * .92, size.height * .36)
      ..lineTo(size.width * .86, size.height * .58)
      ..lineTo(size.width * .18, size.height * .59)
      ..quadraticBezierTo(size.width * .06, size.height * .48, size.width * .10, size.height * .26)
      ..close();
    canvas.drawPath(barrel, teal);
    canvas.drawPath(barrel, goldStroke);
    final muzzle = Rect.fromCenter(
      center: Offset(size.width * .12, size.height * .40),
      width: size.width * .16,
      height: size.height * .36,
    );
    canvas.drawRRect(RRect.fromRectAndRadius(muzzle, const Radius.circular(3)), gold);
    canvas.drawRRect(
      RRect.fromRectAndRadius(muzzle.deflate(3), const Radius.circular(2)),
      Paint()..color = const Color(0xFF170D05),
    );
    final crown = Path()
      ..moveTo(size.width * .45, size.height * .18)
      ..lineTo(size.width * .52, size.height * .02)
      ..lineTo(size.width * .60, size.height * .18)
      ..lineTo(size.width * .70, size.height * .08)
      ..lineTo(size.width * .70, size.height * .24)
      ..lineTo(size.width * .43, size.height * .24)
      ..close();
    canvas.drawPath(crown, gold);
    canvas.drawPath(crown, goldStroke);
  }

  @override
  bool shouldRepaint(covariant _HamsatGiftCannonPainter oldDelegate) => false;
}