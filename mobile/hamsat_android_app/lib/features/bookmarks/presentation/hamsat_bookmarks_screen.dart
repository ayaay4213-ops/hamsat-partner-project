import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatBookmarksScreen extends StatefulWidget {
  const HamsatBookmarksScreen({super.key});

  @override
  State<HamsatBookmarksScreen> createState() => _HamsatBookmarksScreenState();
}

class _HamsatBookmarksScreenState extends State<HamsatBookmarksScreen> {
  late Future<List<_SavedMoment>> _savedFuture;

  @override
  void initState() {
    super.initState();
    _savedFuture = _loadSaved();
  }

  Future<List<_SavedMoment>> _loadSaved() async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');

    final result = await client
        .from('moment_bookmarks')
        .select('moment_id,created_at,moment:moments(id,user_id,body,image_url,video_url,created_at)')
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(100);

    final rows = (result as List)
        .whereType<Map<String, dynamic>>()
        .map((row) {
          final raw = row['moment'];
          if (raw is Map<String, dynamic>) return raw;
          if (raw is List && raw.isNotEmpty && raw.first is Map<String, dynamic>) {
            return raw.first as Map<String, dynamic>;
          }
          return null;
        })
        .whereType<Map<String, dynamic>>()
        .toList();

    if (rows.isEmpty) return [];

    final userIds = rows.map((row) => row['user_id']?.toString())
        .whereType<String>().where((id) => id.isNotEmpty).toSet().toList();
    final profiles = userIds.isEmpty
        ? <Map<String, dynamic>>[]
        : await client.from('profiles')
            .select('id,display_name,handle,avatar_url')
            .inFilter('id', userIds);
    final byId = {for (final profile in profiles) profile['id'].toString(): profile};

    return rows.map((row) => _SavedMoment(
      id: row['id'].toString(),
      body: row['body']?.toString() ?? '',
      imageUrl: row['image_url']?.toString(),
      videoUrl: row['video_url']?.toString(),
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      profile: byId[row['user_id']?.toString()] ?? const {},
    )).toList();
  }

  Future<void> _remove(_SavedMoment moment) async {
    final user = HamsatSupabase.client.auth.currentUser;
    if (user == null) return;
    try {
      await HamsatSupabase.client.from('moment_bookmarks')
          .delete().eq('moment_id', moment.id).eq('user_id', user.id);
      if (!mounted) return;
      setState(() => _savedFuture = _loadSaved());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت إزالة اللحظة من المحفوظات.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذرت إزالة اللحظة: $error')),
      );
    }
  }

  Future<void> _refresh() async {
    final next = _loadSaved();
    setState(() => _savedFuture = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        title: const Text('المحفوظات'),
        backgroundColor: HamsatColors.scaffoldTop,
        foregroundColor: HamsatColors.gold,
        actions: [
          IconButton(onPressed: _refresh, icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: FutureBuilder<List<_SavedMoment>>(
        future: _savedFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
          }
          if (snapshot.hasError) {
            return _message('تعذر تحميل المحفوظات', snapshot.error.toString(), retry: _refresh);
          }
          final moments = snapshot.data ?? [];
          if (moments.isEmpty) {
            return _message('لا توجد لحظات محفوظة', 'ستظهر هنا اللحظات التي تحفظها من صفحة اللحظات.');
          }
          return RefreshIndicator(
            color: HamsatColors.gold,
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: moments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _momentCard(moments[index]),
            ),
          );
        },
      ),
    );
  }

  Widget _message(String title, String subtitle, {VoidCallback? retry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.bookmark_border_rounded, size: 42, color: HamsatColors.gold),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFA8987E), fontSize: 12)),
          if (retry != null) TextButton(onPressed: retry, child: const Text('إعادة المحاولة')),
        ]),
      ),
    );
  }

  Widget _momentCard(_SavedMoment moment) {
    final profile = moment.profile;
    final name = (profile['display_name'] ?? profile['handle'] ?? 'عضو همسات').toString();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF251D13),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: Row(children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: HamsatColors.gold.withValues(alpha: .15),
              backgroundImage: (profile['avatar_url']?.toString().isNotEmpty ?? false)
                  ? NetworkImage(profile['avatar_url'].toString()) : null,
              child: profile['avatar_url'] == null
                  ? const Icon(Icons.person, color: HamsatColors.gold, size: 18) : null,
            ),
            const SizedBox(width: 9),
            Expanded(child: Text(name, style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700))),
            IconButton(
              tooltip: 'إزالة من المحفوظات',
              onPressed: () => _remove(moment),
              icon: const Icon(Icons.bookmark_remove_outlined, color: HamsatColors.gold),
            ),
          ]),
        ),
        if ((moment.imageUrl ?? '').isNotEmpty)
          Image.network(moment.imageUrl!, height: 210, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(height: 80, child: Icon(Icons.broken_image_outlined, color: Colors.white38))),
        if ((moment.videoUrl ?? '').isNotEmpty)
          _SavedMomentVideoPlayer(url: moment.videoUrl!),
        if (moment.body.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: Text(moment.body, textDirection: TextDirection.rtl,
                style: const TextStyle(color: Color(0xFFF4E7CC), height: 1.5)),
          ),
      ]),
    );
  }
}

class _SavedMoment {
  const _SavedMoment({
    required this.id,
    required this.body,
    required this.imageUrl,
    required this.videoUrl,
    required this.createdAt,
    required this.profile,
  });

  final String id;
  final String body;
  final String? imageUrl;
  final String? videoUrl;
  final DateTime? createdAt;
  final Map<String, dynamic> profile;
}


class _SavedMomentVideoPlayer extends StatefulWidget {
  const _SavedMomentVideoPlayer({required this.url});

  final String url;

  @override
  State<_SavedMomentVideoPlayer> createState() => _SavedMomentVideoPlayerState();
}

class _SavedMomentVideoPlayerState extends State<_SavedMomentVideoPlayer> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _initialization = _controller.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    if (!_controller.value.isInitialized) return;
    if (_controller.value.isPlaying) {
      await _controller.pause();
    } else {
      await _controller.play();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 190,
            child: Center(
              child: CircularProgressIndicator(color: HamsatColors.gold),
            ),
          );
        }
        if (snapshot.hasError || !_controller.value.isInitialized) {
          return const SizedBox(
            height: 90,
            child: Center(
              child: Text('تعذر تشغيل الفيديو المحفوظ',
                style: TextStyle(color: Color(0xFFE7CBA1))),
            ),
          );
        }
        return GestureDetector(
          onTap: _togglePlayback,
          child: AspectRatio(
            aspectRatio: _controller.value.aspectRatio > 0
                ? _controller.value.aspectRatio
                : 16 / 9,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VideoPlayer(_controller),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .35),
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Icon(
                      _controller.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: HamsatColors.gold,
                      size: 34,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
