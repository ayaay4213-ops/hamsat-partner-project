import 'package:livekit_client/livekit_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'hamsat_supabase.dart';

class HamsatLiveKitAudio {
  static final Set<HamsatLiveKitAudio> _activeRooms = <HamsatLiveKitAudio>{};
  static bool get hasActiveRoom => _activeRooms.any((audio) => audio.connected);
  Room? _room;
  bool _canPublish = false;
  bool _muted = true;
  bool _roomAudioMuted = false;
  EventsListener<RoomEvent>? _roomEventListener;
  bool get connected => _room?.connectionState == ConnectionState.connected;
  bool get canPublish => _canPublish;
  bool get muted => _muted;
  bool get roomAudioMuted => _roomAudioMuted;

  Future<Map<String, dynamic>> _credentials(String roomId) async {
    final response = await HamsatSupabase.client.functions.invoke(
      'livekit-token',
      body: {'room_id': roomId},
    );
    final data = response.data;
    if (data is! Map)
      throw const AuthException('خادم الصوت لم يُرجع بيانات اتصال صالحة.');
    final result = Map<String, dynamic>.from(data);
    if (result['url'] == null || result['token'] == null) {
      throw AuthException(
        result['error']?.toString() ?? 'تعذّر الحصول على رمز الاتصال الصوتي.',
      );
    }
    return result;
  }

  void _attachRoomEventListener(Room room) {
    _roomEventListener?.dispose();
    final listener = room.createListener();
    _roomEventListener = listener;
    listener.on<TrackSubscribedEvent>((event) {
      if (_roomAudioMuted && event.publication.kind == TrackType.AUDIO) {
        event.publication.disable();
      }
    });
  }

  Future<void> _applyRoomAudioMute(Room room) async {
    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.audioTrackPublications) {
        if (_roomAudioMuted) {
          await publication.disable();
        } else {
          await publication.enable();
        }
      }
    }
  }

  Future<void> connect(String roomId) async {
    if (connected) return;
    final credentials = await _credentials(roomId);
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    try {
      await room.connect(
        credentials['url'].toString(),
        credentials['token'].toString(),
      );
      _room = room;
      _activeRooms.add(this);
      _canPublish = credentials['can_publish'] == true;
      _muted = true;
      _attachRoomEventListener(room);
      await _applyRoomAudioMute(room);
    } catch (_) {
      await room.disconnect();
      rethrow;
    }
  }

  Future<void> refreshPermissions(String roomId) async {
    final wasConnected = connected;
    if (!wasConnected) return;
    final credentials = await _credentials(roomId);
    final nextCanPublish = credentials['can_publish'] == true;
    if (nextCanPublish == _canPublish) return;
    final wasMuted = _muted;
    await disconnect();
    final room = Room(
      roomOptions: const RoomOptions(adaptiveStream: true, dynacast: true),
    );
    try {
      await room.connect(
        credentials['url'].toString(),
        credentials['token'].toString(),
      );
      _room = room;
      _activeRooms.add(this);
      _canPublish = credentials['can_publish'] == true;
      _muted = true;
      _attachRoomEventListener(room);
      await _applyRoomAudioMute(room);
      if (_canPublish && !wasMuted) {
        final participant = room.localParticipant;
        if (participant == null)
          throw const AuthException('تعذّر الوصول إلى المايك المحلي.');
        await participant.setMicrophoneEnabled(true);
        _muted = false;
      }
    } catch (_) {
      await room.disconnect();
      rethrow;
    }
  }

  Future<void> setRoomAudioMuted(bool muted) async {
    _roomAudioMuted = muted;
    final room = _room;
    if (room == null || !connected) return;
    await _applyRoomAudioMute(room);
  }

  Future<void> setMuted(bool muted) async {
    final room = _room;
    if (room == null || !connected)
      throw const AuthException('الصوت غير متصل.');
    if (!muted && !_canPublish) {
      throw const AuthException('احجزي مقعدًا أولًا لتفعيل المايك.');
    }
    if (!_canPublish && muted) {
      _muted = true;
      return;
    }
    final participant = room.localParticipant;
    if (participant == null)
      throw const AuthException('تعذّر الوصول إلى المايك المحلي.');
    await participant.setMicrophoneEnabled(!muted);
    _muted = muted;
  }

  Future<void> disconnect() async {
    final room = _room;
    _roomEventListener?.dispose();
    _roomEventListener = null;
    _activeRooms.remove(this);
    _room = null;
    _canPublish = false;
    _muted = true;
    if (room != null) await room.disconnect();
  }
}
