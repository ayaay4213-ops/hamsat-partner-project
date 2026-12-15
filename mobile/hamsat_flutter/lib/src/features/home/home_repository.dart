import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/hamsat_supabase.dart';

class HamsatHomeData {
  const HamsatHomeData({
    required this.profile,
    required this.rooms,
    required this.walletBalance,
    required this.isAdmin,
  });
  final Map<String, dynamic>? profile;
  final List<Map<String, dynamic>> rooms;
  final num walletBalance;
  final bool isAdmin;
}

class HomeRepository {
  SupabaseClient get _client => HamsatSupabase.client;

  static const _profileColumns =
      'id,public_id,handle,display_name,bio,country,age,gender,role,vip_level,'
      'wealth_level,charisma_level,color,avatar_url,cover_url,background_url,'
      'equipped_frame_id,equipped_emoji_pack_id,equipped_entrance_id,equipped_bubble_id,'
      'equipped_special_id,equipped_profile_frame_id,equipped_sound_frame_id,equipped_voice_wave_id,created_at';

  String _safeHandle(dynamic raw, dynamic publicId) {
    final handle = (raw ?? '').toString().trim().toLowerCase();
    if (handle.isNotEmpty &&
        !handle.contains('@') &&
        !RegExp(
          r'(gmail|yahoo|hotmail|outlook|icloud)\.com$',
        ).hasMatch(handle)) {
      return handle;
    }
    return publicId == null ? 'عضو' : 'member$publicId';
  }

  Future<HamsatHomeData> load() async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');

    final results = await Future.wait([
      _client
          .from('profiles')
          .select(_profileColumns)
          .eq('id', user.id)
          .maybeSingle(),
      _client
          .from('wallets')
          .select('balance')
          .eq('user_id', user.id)
          .maybeSingle(),
      _client
          .from('rooms')
          .select(
            'id,public_id,owner_id,title,topic,description,cover_url,room_emoji,created_at,seat_limit',
          )
          .order('created_at', ascending: false)
          .limit(100),
      _client.rpc('get_public_room_presence'),
    ]);

    final profile = results[0] as Map<String, dynamic>?;
    final wallet = results[1] as Map<String, dynamic>?;
    final roomRows = (results[2] as List).cast<Map<String, dynamic>>();
    final presenceRows = (results[3] as List).cast<Map<String, dynamic>>();

    final ownerIds = roomRows
        .map((room) => room['owner_id'])
        .whereType<String>()
        .toSet()
        .toList();
    Map<String, Map<String, dynamic>> owners = {};
    if (ownerIds.isNotEmpty) {
      final ownerRows = await _client
          .from('profiles')
          .select(
            'id,public_id,handle,display_name,color,avatar_url,vip_level,country',
          )
          .inFilter('id', ownerIds);
      owners = {for (final owner in ownerRows) owner['id'].toString(): owner};
    }

    final presence = <String, int>{
      for (final row in presenceRows)
        row['room_id'].toString(): (row['active_count'] as num?)?.toInt() ?? 0,
    };

    final rooms = roomRows.map((room) {
      final owner = owners[room['owner_id']] ?? const <String, dynamic>{};
      return <String, dynamic>{
        ...room,
        'public_room_id':
            'ROOM-${(room['public_id'] ?? '').toString().padLeft(6, '0')}',
        'member_count': presence[room['id'].toString()] ?? 0,
        'owner_name': owner['display_name'] ?? 'عضو',
        'owner_handle': _safeHandle(owner['handle'], owner['public_id']),
        'owner_avatar_url': owner['avatar_url'],
        'owner_vip_level': owner['vip_level'] ?? 0,
        'owner_country': owner['country'] ?? '',
      };
    }).toList();

    var isAdmin = false;
    try {
      isAdmin = (await _client.rpc('is_admin')) == true;
    } catch (_) {}

    return HamsatHomeData(
      isAdmin: isAdmin,
      profile: profile == null
          ? null
          : {
              ...profile,
              'safe_handle': _safeHandle(
                profile['handle'],
                profile['public_id'],
              ),
            },
      rooms: rooms,
      walletBalance: (wallet?['balance'] as num?) ?? 0,
    );
  }

  Future<Map<String, int>> loadPresenceCounts() async {
    final rows = await _client.rpc('get_public_room_presence') as List;
    return {
      for (final row in rows.cast<Map<String, dynamic>>())
        row['room_id'].toString(): (row['active_count'] as num?)?.toInt() ?? 0,
    };
  }

  Future<String> uploadProfileImage(dynamic file, String folder) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
    final name = file.name.toString();
    final ext = name.split('.').last.toLowerCase();
    final mime = switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => throw const AuthException('الصيغ المدعومة JPG وPNG وWEBP فقط.'),
    };
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024)
      throw const AuthException('حجم الصورة يجب ألا يتجاوز 5 ميغابايت.');
    final path =
        user.id +
        '/' +
        folder +
        '/' +
        DateTime.now().microsecondsSinceEpoch.toString() +
        '.' +
        (ext == 'jpeg' ? 'jpg' : ext);
    await _client.storage
        .from('hamsat-media')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: mime, upsert: false),
        );
    return _client.storage.from('hamsat-media').getPublicUrl(path);
  }

  Future<void> saveMyProfile({
    required String handle,
    required String displayName,
    required String bio,
    required String country,
    String? avatarUrl,
    String? coverUrl,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw const AuthException('يرجى تسجيل الدخول أولًا.');
    final normalizedHandle = handle.trim().toLowerCase();
    if (normalizedHandle.isEmpty ||
        normalizedHandle.contains('@') ||
        RegExp(
          r'(gmail|yahoo|hotmail|outlook|icloud)\.com$',
        ).hasMatch(normalizedHandle)) {
      throw const AuthException('اختاري اسم مستخدم لا يكشف بريدك الإلكتروني.');
    }
    if (displayName.trim().isEmpty) {
      throw const AuthException('اكتبي الاسم الذي سيظهر للأعضاء.');
    }
    await _client.from('profiles').upsert({
      'id': user.id,
      'handle': normalizedHandle,
      'display_name': displayName.trim(),
      'bio': bio.trim(),
      'country': country.trim(),
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (coverUrl != null) 'cover_url': coverUrl,
    }, onConflict: 'id');
  }
}
