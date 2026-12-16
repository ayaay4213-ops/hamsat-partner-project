import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class RoomGamesScreen extends StatefulWidget {
  const RoomGamesScreen({
    super.key,
    required this.roomId,
    required this.isHost,
  });
  final String roomId;
  final bool isHost;
  @override
  State<RoomGamesScreen> createState() => _RoomGamesScreenState();
}

class _RoomGamesScreenState extends State<RoomGamesScreen> {
  final _client = HamsatSupabase.client;
  List<Map<String, dynamic>> _games = [];
  Map<String, dynamic>? _session;
  Map<String, dynamic>? _state;
  bool _loading = true;
  String? _error;
  String? _busy;
  RealtimeChannel? _roomChannel;
  RealtimeChannel? _sessionChannel;
  String? _subscribedSessionId;

  @override
  void initState() {
    super.initState();
    _subscribeRoom();
    _load();
  }

  void _subscribeRoom() {
    _roomChannel = _client.channel('flutter-room-games-${widget.roomId}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'room_game_sessions',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'room_id',
          value: widget.roomId,
        ),
        callback: (_) => _load(),
      )
      ..subscribe();
  }

  void _subscribeSession(String? sessionId) {
    if (_subscribedSessionId == sessionId) return;
    final old = _sessionChannel;
    _sessionChannel = null;
    _subscribedSessionId = sessionId;
    if (old != null) _client.removeChannel(old);
    if (sessionId == null) return;
    _sessionChannel = _client.channel('flutter-room-game-session-$sessionId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'room_game_players',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'session_id',
          value: sessionId,
        ),
        callback: (_) => _load(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'room_game_answers',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'session_id',
          value: sessionId,
        ),
        callback: (_) => _load(),
      )
      ..subscribe();
  }

  @override
  void dispose() {
    final roomChannel = _roomChannel;
    final sessionChannel = _sessionChannel;
    if (roomChannel != null) _client.removeChannel(roomChannel);
    if (sessionChannel != null) _client.removeChannel(sessionChannel);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final games = await _client.rpc('list_room_games');
      final active = await _client
          .from('room_game_sessions')
          .select('id,status,game_id,host_id,created_at')
          .eq('room_id', widget.roomId)
          .inFilter('status', ['lobby', 'active'])
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      _subscribeSession(active?['id']?.toString());
      Map<String, dynamic>? state;
      if (active != null) {
        final value = await _client.rpc(
          'room_game_state',
          params: {'p_session_id': active['id']},
        );
        if (value is Map) state = Map<String, dynamic>.from(value);
      }
      if (mounted)
        setState(() {
          _games = (games as List).cast<Map<String, dynamic>>();
          _session = active;
          _state = state;
          _loading = false;
          _error = null;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = error.toString();
        });
    }
  }

  Future<void> _action(String name, Map<String, dynamic> args) async {
    setState(() => _busy = name);
    try {
      await _client.rpc(name, params: args);
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _create(String gameId) async {
    setState(() => _busy = gameId);
    try {
      await _client.rpc(
        'room_game_create',
        params: {'p_room_id': widget.roomId, 'p_game_id': gameId},
      );
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    final state = _state;
    final status =
        state?['status']?.toString() ?? session?['status']?.toString() ?? '';
    final players =
        (state?['players'] as List?)?.cast<Map<String, dynamic>>() ?? [];
    final question = state?['question'] as Map<String, dynamic>?;
    final options =
        (question?['options'] as List?)?.map((e) => e.toString()).toList() ??
        [];
    final myAnswer = state?['my_answer'] as Map<String, dynamic>?;
    final currentUserId = _client.auth.currentUser?.id;
    final isSessionHost = session?['host_id'] == currentUserId;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ألعاب الغرفة'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            )
          : _error != null
          ? Center(child: Text(_error!, textAlign: TextAlign.center))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (session == null) ...[
                    const Text(
                      'الألعاب الجماعية',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (!widget.isHost)
                      const Text(
                        'مضيف الغرفة هو من يبدأ جولة جديدة.',
                        style: TextStyle(color: Colors.white60),
                      ),
                    ..._games.map(
                      (game) => Card(
                        color: HamsatApp.surface,
                        child: ListTile(
                          leading: const Icon(
                            Icons.quiz_outlined,
                            color: HamsatApp.gold,
                          ),
                          title: Text(game['name']?.toString() ?? 'لعبة'),
                          subtitle: Text(game['description']?.toString() ?? ''),
                          trailing: widget.isHost
                              ? FilledButton(
                                  onPressed: _busy == null
                                      ? () => _create(game['id'].toString())
                                      : null,
                                  child: const Text('إنشاء جولة'),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ] else ...[
                    Text(
                      _games
                              .where((g) => g['id'] == session['game_id'])
                              .firstOrNull?['name']
                              ?.toString() ??
                          'جولة همسات',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      status == 'lobby'
                          ? 'بانتظار بدء الجولة'
                          : 'السؤال ${(state?['current_question_index'] as num? ?? 0) + 1} من ${state?['question_count'] ?? 0}',
                      style: const TextStyle(color: HamsatApp.teal),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'اللاعبون',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    ...players.map(
                      (p) => ListTile(
                        dense: true,
                        leading: const Icon(
                          Icons.person,
                          color: HamsatApp.gold,
                        ),
                        title: Text(p['display_name']?.toString() ?? 'عضو'),
                        trailing: Text('${p['score'] ?? 0} نقطة'),
                      ),
                    ),
                    if (status == 'lobby') ...[
                      if (!players.any((p) => p['user_id'] == currentUserId))
                        FilledButton(
                          onPressed: _busy == null
                              ? () => _action('room_game_join', {
                                  'p_session_id': session['id'],
                                })
                              : null,
                          child: const Text('انضم إلى الجولة'),
                        ),
                      if (isSessionHost)
                        FilledButton(
                          onPressed: _busy == null
                              ? () => _action('room_game_start', {
                                  'p_session_id': session['id'],
                                })
                              : null,
                          child: const Text('بدء الجولة (لاعبان على الأقل)'),
                        ),
                    ],
                    if (status == 'active' && question != null) ...[
                      const Divider(height: 28),
                      Text(
                        question['question']?.toString() ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (myAnswer == null)
                        ...List.generate(
                          options.length,
                          (index) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: _busy == null
                                    ? () => _action('room_game_answer', {
                                        'p_session_id': session['id'],
                                        'p_answer_index': index,
                                      })
                                    : null,
                                child: Text(options[index]),
                              ),
                            ),
                          ),
                        )
                      else
                        Text(
                          myAnswer['is_correct'] == true
                              ? 'إجابة صحيحة!'
                              : 'تم تسجيل إجابتك.',
                          style: TextStyle(
                            color: myAnswer['is_correct'] == true
                                ? Colors.greenAccent
                                : Colors.white70,
                          ),
                        ),
                      if (isSessionHost)
                        FilledButton(
                          onPressed: _busy == null
                              ? () => _action('room_game_next', {
                                  'p_session_id': session['id'],
                                })
                              : null,
                          child: const Text('السؤال التالي'),
                        ),
                    ],
                    if (isSessionHost &&
                        status != 'completed' &&
                        status != 'cancelled')
                      TextButton(
                        onPressed: _busy == null
                            ? () => _action('room_game_cancel', {
                                'p_session_id': session['id'],
                              })
                            : null,
                        child: const Text('إنهاء الجولة'),
                      ),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'تتزامن الجولة مع أعضاء الغرفة، وتُحفظ الإجابات والنقاط على الخادم.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                ],
              ),
            ),
    );
  }
}
