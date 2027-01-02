import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';
import 'hamsat_777_fruit_wheel_screen.dart';

class HamsatRoomGamesScreen extends StatefulWidget {
  const HamsatRoomGamesScreen({super.key, required this.roomId, required this.roomTitle, required this.ownerId});
  final String roomId;
  final String roomTitle;
  final String ownerId;
  @override
  State<HamsatRoomGamesScreen> createState() => _HamsatRoomGamesScreenState();
}

class _HamsatRoomGamesScreenState extends State<HamsatRoomGamesScreen> {
  final SupabaseClient _db = HamsatSupabase.client;
  RealtimeChannel? _sessionChannel, _playersChannel, _answersChannel;
  Timer? _poller;
  List<Map<String,dynamic>> _games = [];
  Map<String,dynamic>? _session, _state, _answerResult;
  bool _loading = true, _busy = false;
  String? _error;
  String? get _uid => _db.auth.currentUser?.id;
  String? get _sid => _session?['id']?.toString();
  String get _status => (_state?['status'] ?? _session?['status'] ?? '').toString();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    if (mounted) setState(() { _loading = true; _error = null; });
    try {
      final row = await _db.from('room_game_sessions').select('id,host_id,status')
        .eq('room_id', widget.roomId).inFilter('status', ['lobby','active'])
        .order('created_at', ascending: false).limit(1).maybeSingle();
      if (row == null) {
        _clearChannels();
        _session = null; _state = null;
        if (_uid == widget.ownerId) {
          final result = await _db.rpc('list_room_games');
          _games = List<Map<String,dynamic>>.from(result as List);
        }
      } else {
        final next = Map<String,dynamic>.from(row);
        final changed = _sid != next['id'].toString();
        _session = next;
        if (changed) _subscribe(next['id'].toString());
        await _refresh();
      }
    } catch (e) { _error = _friendly(e); }
    if (mounted) setState(() => _loading = false);
  }

  void _clearChannels() {
    _poller?.cancel(); _poller = null;
    for (final c in [_sessionChannel,_playersChannel,_answersChannel]) {
      if (c != null) _db.removeChannel(c);
    }
    _sessionChannel = null; _playersChannel = null; _answersChannel = null;
  }

  void _subscribe(String id) {
    _clearChannels();
    _sessionChannel = _db.channel('flutter-game-session-$id')
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'room_game_sessions',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq,column: 'id',value: id), callback: (_) => _refresh())
      ..subscribe();
    _playersChannel = _db.channel('flutter-game-players-$id')
      ..onPostgresChanges(event: PostgresChangeEvent.all, schema: 'public', table: 'room_game_players',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq,column: 'session_id',value: id), callback: (_) => _refresh())
      ..subscribe();
    _answersChannel = _db.channel('flutter-game-answers-$id')
      ..onPostgresChanges(event: PostgresChangeEvent.insert, schema: 'public', table: 'room_game_answers',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq,column: 'session_id',value: id), callback: (_) => _refresh())
      ..subscribe();
    _poller = Timer.periodic(const Duration(seconds: 4), (_) => _refresh());
  }

  Future<void> _refresh() async {
    final id = _sid; if (id == null) return;
    try {
      final value = await _db.rpc('room_game_state',params: {'p_session_id':id});
      if (!mounted) return;
      final data = Map<String,dynamic>.from(value as Map);
      final oldQuestion = _state?['current_question_index'];
      if (oldQuestion != data['current_question_index']) _answerResult = null;
      setState(() { _state = data; _session = {...?_session,'status':data['status']}; });
      if (data['status'] == 'completed' || data['status'] == 'cancelled') _poller?.cancel();
    } catch (e) { if (mounted && _error == null) setState(() => _error = _friendly(e)); }
  }

  Future<void> _do(Future<void> Function() action) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try { await action(); } catch (e) { if (mounted) setState(() => _error = _friendly(e)); }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _create(String gameId) => _do(() async {
    final id = await _db.rpc('room_game_create',params: {'p_room_id':widget.roomId,'p_game_id':gameId});
    _session = {'id':id.toString(),'host_id':_uid,'status':'lobby'};
    _subscribe(id.toString()); await _refresh();
  });
  Future<void> _join() => _do(() async {
    await _db.rpc('room_game_join',params: {'p_session_id':_sid}); await _refresh();
  });
  Future<void> _start() => _do(() async {
    await _db.rpc('room_game_start',params: {'p_session_id':_sid}); await _refresh();
  });
  Future<void> _next() => _do(() async {
    await _db.rpc('room_game_next',params: {'p_session_id':_sid});
    _answerResult = null; await _refresh();
  });
  Future<void> _answer(int index) => _do(() async {
    final result = await _db.rpc('room_game_answer',params: {'p_session_id':_sid,'p_answer_index':index});
    if (mounted) setState(() => _answerResult = Map<String,dynamic>.from(result as Map));
    await _refresh();
  });
  Future<void> _cancel() => _do(() async {
    await _db.rpc('room_game_cancel',params: {'p_session_id':_sid}); await _load();
  });
  String _friendly(Object e) { final s=e.toString().replaceFirst('Exception: ',''); return s.length>220?s.substring(0,220):s; }

  @override
  void dispose() { _clearChannels(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(backgroundColor: HamsatColors.background,foregroundColor: HamsatColors.gold,title: const Text('ألعاب الغرفة'),
      actions:[IconButton(onPressed:_loading||_busy?null:_load,icon:const Icon(Icons.refresh))]),
    body:_loading?const Center(child:CircularProgressIndicator(color:HamsatColors.gold)):
      RefreshIndicator(color:HamsatColors.gold,onRefresh:_load,child:ListView(padding:const EdgeInsets.all(16),children:[
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:HamsatColors.surface,borderRadius:BorderRadius.circular(16)),
          child:Column(children:[const Icon(Icons.sports_esports,color:HamsatColors.gold,size:32),const SizedBox(height:8),
            Text(widget.roomTitle,style:const TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.bold)),
            const Text('مسابقة مباشرة ومتزامنة لأعضاء الغرفة',style:TextStyle(color:Colors.white60,fontSize:12))])),
        if(_error!=null) _errorBox(_error!),
        if(_session==null) ..._catalogWidgets(),
        if(_session!=null) ..._sessionWidgets(),
      ])),
  );

  List<Widget> _catalogWidgets() {
    if(_uid!=widget.ownerId) return [const Padding(padding:EdgeInsets.only(top:18),child:Text('لا توجد جولة مفتوحة. مضيف الغرفة يستطيع بدء لعبة.',textDirection:TextDirection.rtl,style:TextStyle(color:Colors.white70)))];
    if(_games.isEmpty) return [_fruitWheelTile(), const Padding(padding:EdgeInsets.only(top:18),child:Text('لا توجد ألعاب أسئلة متاحة حالياً.',textDirection:TextDirection.rtl,style:TextStyle(color:Colors.white70)))];
    return [const Padding(padding:EdgeInsets.only(top:18),child:Text('اختاري لعبة لبدء جولة',textDirection:TextDirection.rtl,style:TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.bold,fontSize:17))),
      _fruitWheelTile(),
      ..._games.map((g)=>Card(color:HamsatColors.surface,child:ListTile(
        leading:CircleAvatar(backgroundColor:HamsatColors.scaffoldTop,child:Text((g['icon']??'🎮').toString())),
        title:Text(g['name'].toString(),style:const TextStyle(color:Color(0xFFF4E7CC))),
        subtitle:Text((g['description']??'').toString(),style:const TextStyle(color:Colors.white54)),
        trailing:const Icon(Icons.play_circle,color:HamsatColors.gold),onTap:_busy?null:()=>_create(g['id'].toString()))))];
  }

  Widget _fruitWheelTile() => Card(
    color: HamsatColors.surface,
    child: ListTile(
      leading: const CircleAvatar(
        backgroundColor: HamsatColors.scaffoldTop,
        child: Text('777', style: TextStyle(color: HamsatColors.gold, fontWeight: FontWeight.w900)),
      ),
      title: const Text('777 فواكه الحظ', style: TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.bold)),
      subtitle: const Text('عجلة فواكه دائرية — دوران مجاني ونقاط لعب', style: TextStyle(color: Colors.white54)),
      trailing: const Icon(Icons.play_circle, color: HamsatColors.gold),
      onTap: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => Hamsat777FruitWheelScreen(roomId: widget.roomId, roomTitle: widget.roomTitle),
      )),
    ),
  );

  List<Widget> _sessionWidgets() {
    final s=_state??<String,dynamic>{};
    final players=List<Map<String,dynamic>>.from(s['players'] as List? ?? const []);
    final q=s['question'] is Map?Map<String,dynamic>.from(s['question'] as Map):null;
    final options=List<dynamic>.from(q?['options'] as List? ?? const []);
    final myAnswer=s['my_answer'];
    final answered=myAnswer!=null||_answerResult!=null;
    final isPlayer=players.any((p)=>p['user_id']?.toString()==_uid);
    final host=s['host_id']?.toString()==_uid;
    final answerCorrect=(_answerResult?['is_correct'] ?? (myAnswer is Map ? myAnswer['is_correct'] : null))==true;
    final index=(s['current_question_index'] as num?)?.toInt()??0;
    final total=(s['question_count'] as num?)?.toInt()??0;
    return [
      const SizedBox(height:16),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:HamsatColors.surface,borderRadius:BorderRadius.circular(16)),
        child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Row(children:[const Icon(Icons.people,color:HamsatColors.gold),const SizedBox(width:8),Expanded(child:Text('اللاعبون (${players.length})',style:const TextStyle(color:Color(0xFFF4E7CC),fontWeight:FontWeight.bold))),
            Text(_status=='lobby'?'انتظار':_status=='active'?'مباشرة':'منتهية',style:const TextStyle(color:HamsatColors.gold))]),
          ...players.map((p)=>ListTile(dense:true,contentPadding:EdgeInsets.zero,leading:const Icon(Icons.person,color:HamsatColors.gold),
            title:Text(p['display_name']?.toString()??'عضو',style:const TextStyle(color:Color(0xFFE9DFC9))),
            trailing:Text('${p['score']??0} نقطة',style:const TextStyle(color:HamsatColors.gold)))),
          if(_status=='lobby') ...[
            const Text('يجب وجود لاعبين على الأقل لبدء الجولة.',textDirection:TextDirection.rtl,style:TextStyle(color:Colors.white60,fontSize:12)),
            if(!host&&!isPlayer) FilledButton(onPressed:_busy?null:_join,child:const Text('انضم إلى الجولة')),
            if(!host&&isPlayer) const Text('أنتِ ضمن اللاعبين. بانتظار المضيف لبدء الجولة.',textDirection:TextDirection.rtl,style:TextStyle(color:HamsatColors.gold,fontSize:12)),
            if(host) FilledButton(onPressed:_busy||players.length<2?null:_start,child:const Text('ابدأ الجولة')),
            if(host) TextButton(onPressed:_busy?null:_cancel,child:const Text('إلغاء الجولة')),
          ],
        ])),
      if(_status=='active'&&q!=null) ...[
        const SizedBox(height:16),
        Text('السؤال ${index+1} من $total',textDirection:TextDirection.rtl,style:const TextStyle(color:HamsatColors.gold,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:HamsatColors.surface,borderRadius:BorderRadius.circular(16)),
          child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            Text(q['question']?.toString()??'',textDirection:TextDirection.rtl,style:const TextStyle(color:Color(0xFFF4E7CC),fontSize:17,fontWeight:FontWeight.bold)),
            const SizedBox(height:12),
            ...List.generate(options.length,(i)=>Padding(padding:const EdgeInsets.only(bottom:8),child:OutlinedButton(
              onPressed:_busy||answered?null:()=>_answer(i),style:OutlinedButton.styleFrom(foregroundColor:HamsatColors.gold,side:BorderSide(color:HamsatColors.gold.withValues(alpha:.4))),
              child:Text(options[i].toString(),style:const TextStyle(color:Color(0xFFE9DFC9)))))),
            if(answered) Text(answerCorrect?'إجابة صحيحة! +1 نقطة':'إجابة غير صحيحة',textDirection:TextDirection.rtl,style:TextStyle(color:answerCorrect?HamsatColors.gold:Colors.orangeAccent,fontWeight:FontWeight.bold)),
            if(host) Padding(padding:const EdgeInsets.only(top:10),child:FilledButton(onPressed:_busy?null:_next,child:const Text('السؤال التالي / إنهاء'))),
          ])),
      ],
      if(_status=='completed') const Padding(padding:EdgeInsets.only(top:16),child:Text('انتهت الجولة! النتائج ظاهرة بجانب أسماء اللاعبين.',textDirection:TextDirection.rtl,style:TextStyle(color:HamsatColors.gold,fontWeight:FontWeight.bold))),
    ];
  }

  Widget _errorBox(String message)=>Container(margin:const EdgeInsets.only(top:12),padding:const EdgeInsets.all(12),
    decoration:BoxDecoration(color:Colors.red.withValues(alpha:.1),borderRadius:BorderRadius.circular(12)),
    child:Text(message,textDirection:TextDirection.rtl,style:const TextStyle(color:Colors.orangeAccent,fontSize:12)));
}
