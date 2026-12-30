import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatMomentsScreen extends StatefulWidget {
  const HamsatMomentsScreen({super.key, this.session, this.profileId, this.hashtag});

  final Session? session;
  final String? profileId;
  final String? hashtag;

  @override
  State<HamsatMomentsScreen> createState() => _HamsatMomentsScreenState();
}

class _HamsatMomentsScreenState extends State<HamsatMomentsScreen> {
  final _composer = TextEditingController();
  late Future<List<_Moment>> _feed;
  bool _publishing = false;
  String _selectedCategory = 'all';
  String _selectedTab = 'trending';
  String _selectedVisibility = 'public';
  String _selectedCommentPolicy = 'everyone';

  static const _categories = <String, String>{
    'all': 'الكل',
    'entertainment': 'الترفيه',
    'daily': 'الحياة اليومية',
    'travel': 'السفر',
    'music': 'الموسيقى',
    'love': 'الحب',
    'humor': 'الفكاهة',
    'gaming': 'الألعاب',
    'other': 'أخرى',
  };
  XFile? _pickedImage;
  XFile? _pickedVideo;
  final ImagePicker _imagePicker = ImagePicker();
  final Set<String> _likedMomentIds = {};
  final Set<String> _bookmarkedMomentIds = {};

  @override
  void initState() {
    super.initState();
    _feed = _loadFeed();
  }

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<List<_Moment>> _loadFeed() async {
    final client = HamsatSupabase.client;
    var query = client.from('moments')
        .select('id,user_id,body,image_url,video_url,created_at,visibility,comment_policy')
        .eq('is_hidden', false);
    if (widget.profileId != null) query = query.eq('user_id', widget.profileId!);
    final tag = widget.hashtag?.replaceFirst(RegExp(r'^#'), '').trim();
    if (tag != null && tag.isNotEmpty) query = query.ilike('body', '%#$tag%');
    if (_selectedCategory != 'all' && tag == null && widget.profileId == null) query = query.eq('category', _selectedCategory);
    if (_selectedTab == 'following') {
      final follows = await client.from('user_follows').select('followed_id')
          .eq('follower_id', client.auth.currentUser!.id);
      final followedIds = List<Map<String, dynamic>>.from(follows)
          .map((row) => row['followed_id'].toString()).toList();
      if (followedIds.isEmpty) return [];
      query = query.inFilter('user_id', followedIds);
    }
    final rows = List<Map<String, dynamic>>.from(
      await query.order('created_at', ascending: false).limit(50),
    );
    final currentUserId = client.auth.currentUser?.id;
    if (currentUserId != null) {
      final mutedRows = List<Map<String, dynamic>>.from(await client
          .from('moment_mutes')
          .select('muted_user_id')
          .eq('user_id', currentUserId));
      final mutedIds = mutedRows.map((row) => row['muted_user_id'].toString()).toSet();
      rows.removeWhere((row) => mutedIds.contains(row['user_id'].toString()));
    }
    if (rows.isEmpty) return [];
    final momentIds = rows.map((row) => row['id'].toString()).toList();
    if (currentUserId != null) {
      try {
        await client.rpc('record_moment_views', params: {
          'p_moment_ids': momentIds.take(50).toList(),
        });
      } catch (_) {
        // View tracking must never prevent the moments feed from loading.
      }
    }
    final likeRows = List<Map<String, dynamic>>.from(await client
      .from('moment_likes')
      .select('moment_id,user_id')
      .inFilter('moment_id', momentIds));
    final bookmarkRows = currentUserId == null ? <Map<String, dynamic>>[] :
      List<Map<String, dynamic>>.from(await client.from('moment_bookmarks')
        .select('moment_id').eq('user_id', currentUserId).inFilter('moment_id', momentIds));
    _bookmarkedMomentIds
      ..clear()
      ..addAll(bookmarkRows.map((row) => row['moment_id'].toString()));
    final likeCounts = <String, int>{};
    final likedIds = <String>{};
    for (final like in likeRows) {
      final momentId = like['moment_id'].toString();
      likeCounts[momentId] = (likeCounts[momentId] ?? 0) + 1;
      if (like['user_id'] == currentUserId) likedIds.add(momentId);
    }
    _likedMomentIds
      ..clear()
      ..addAll(likedIds);
    final ids = rows.map((row) => row['user_id']).whereType<String>().toSet().toList();
    final people = ids.isEmpty
        ? <Map<String, dynamic>>[]
        : List<Map<String, dynamic>>.from(
            await client.from('profiles')
                .select('id,display_name,handle,avatar_url,public_id')
                .inFilter('id', ids),
          );
    final byId = {for (final person in people) person['id']: person};
    // Comment permission is supplementary UI state: a missing or temporarily
    // failing RPC must not take down the entire moments feed.
    final canCommentById = <String, bool>{};
    if (currentUserId != null) {
      await Future.wait(rows.map((row) async {
        try {
          final result = await client.rpc(
            'hamsat_can_comment_on_moment',
            params: {'p_moment_id': row['id'], 'p_user_id': currentUserId},
          );
          canCommentById[row['id'].toString()] = result.data == true;
        } catch (_) {
          canCommentById[row['id'].toString()] = false;
        }
      }));
    }
    return rows.map((row) {
      final person = byId[row['user_id']] ?? <String, dynamic>{};
      return _Moment(
        id: row['id'].toString(),
        userId: row['user_id'].toString(),
        body: (row['body'] ?? '').toString(),
        imageUrl: row['image_url']?.toString(),
        videoUrl: row['video_url']?.toString(),
        createdAt: DateTime.tryParse(row['created_at']?.toString() ?? '') ?? DateTime.now(),
        displayName: (person['display_name'] ?? 'عضو همسات').toString(),
        handle: (person['handle'] ?? '').toString(),
        avatarUrl: person['avatar_url']?.toString(),
        likesCount: likeCounts[row['id'].toString()] ?? 0,
        likedByMe: likedIds.contains(row['id'].toString()),
        canComment: canCommentById[row['id'].toString()] ?? false,
      );
    }).toList()..sort((a, b) => _selectedTab == 'trending'
        ? b.likesCount.compareTo(a.likesCount)
        : b.createdAt.compareTo(a.createdAt));
  }

  Future<void> _refresh() async {
    final next = _loadFeed();
    setState(() => _feed = next);
    await next;
  }

  Future<void> _publish() async {
    final body = _composer.text.trim();
    if ((body.isEmpty && _pickedImage == null && _pickedVideo == null) || _publishing) return;
    if (body.length > 500) {
      _notice('اللحظة يجب ألا تتجاوز 500 حرف.');
      return;
    }
    setState(() => _publishing = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      String? imageUrl;
      String? videoUrl;
      final selectedVideo = _pickedVideo;
      if (selectedVideo != null) {
        final bytes = await selectedVideo.length();
        if (bytes <= 0 || bytes > 50 * 1024 * 1024) {
          throw Exception('حجم الفيديو يجب ألا يتجاوز 50 ميغابايت.');
        }
        final extension = selectedVideo.path.split('.').last.toLowerCase();
        final mimeType = selectedVideo.mimeType ?? switch (extension) {
          'webm' => 'video/webm',
          'mov' => 'video/quicktime',
          _ => 'video/mp4',
        };
        if (!['video/mp4', 'video/webm', 'video/quicktime'].contains(mimeType)) {
          throw Exception('صيغة الفيديو غير مدعومة. استخدمي MP4 أو WebM أو MOV.');
        }
        final storagePath = '${user.id}/moments/${DateTime.now().microsecondsSinceEpoch}.$extension';
        await HamsatSupabase.client.storage.from('hamsat-media').upload(
          storagePath, File(selectedVideo.path),
          fileOptions: FileOptions(contentType: mimeType, upsert: false),
        );
        videoUrl = HamsatSupabase.client.storage.from('hamsat-media').getPublicUrl(storagePath);
      }
      final selectedImage = _pickedImage;
      if (selectedImage != null) {
        final storagePath = '${user.id}/moments/${DateTime.now().microsecondsSinceEpoch}.jpg';
        await HamsatSupabase.client.storage.from('hamsat-media').upload(
          storagePath,
          File(selectedImage.path),
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: false),
        );
        imageUrl = HamsatSupabase.client.storage.from('hamsat-media').getPublicUrl(storagePath);
      }
      await HamsatSupabase.client.from('moments').insert({
        'user_id': user.id,
        'body': body,
        if (imageUrl != null) 'image_url': imageUrl,
        if (videoUrl != null) 'video_url': videoUrl,
        'category': _selectedCategory,
        'visibility': _selectedVisibility,
        'comment_policy': _selectedCommentPolicy,
      });
      _composer.clear();
      setState(() { _pickedImage = null; _pickedVideo = null; });
      await _refresh();
      if (mounted) _notice('تم نشر لحظتك.');
    } catch (error) {
      if (mounted) _notice('تعذر نشر اللحظة: $error');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 78,
        maxWidth: 1440,
      );
      if (image != null && mounted) setState(() { _pickedImage = image; _pickedVideo = null; });
    } catch (error) {
      if (mounted) _notice('تعذر اختيار الصورة: $error');
    }
  }


  Future<void> _pickVideo() async {
    try {
      final video = await _imagePicker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 2),
      );
      if (video != null && mounted) {
        final bytes = await video.length();
        if (bytes > 50 * 1024 * 1024) {
          _notice('حجم الفيديو أكبر من 50 ميغابايت.');
          return;
        }
        setState(() { _pickedVideo = video; _pickedImage = null; });
      }
    } catch (error) {
      if (mounted) _notice('تعذر اختيار الفيديو: $error');
    }
  }

  Future<void> _toggleLike(_Moment moment) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final wasLiked = _likedMomentIds.contains(moment.id);
    setState(() {
      if (wasLiked) {
        _likedMomentIds.remove(moment.id);
      } else {
        _likedMomentIds.add(moment.id);
      }
    });
    try {
      if (wasLiked) {
        await client.from('moment_likes').delete()
          .eq('moment_id', moment.id).eq('user_id', user.id);
      } else {
        await client.from('moment_likes').insert({
          'moment_id': moment.id,
          'user_id': user.id,
        });
      }
      await _refresh();
    } catch (error) {
      if (mounted) {
        setState(() {
          if (wasLiked) {
            _likedMomentIds.add(moment.id);
          } else {
            _likedMomentIds.remove(moment.id);
          }
        });
        _notice('تعذر تحديث الإعجاب: $error');
      }
    }
  }

  Future<void> _toggleBookmark(_Moment moment) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null) return;
    final wasSaved = _bookmarkedMomentIds.contains(moment.id);
    setState(() {
      if (wasSaved) { _bookmarkedMomentIds.remove(moment.id); }
      else { _bookmarkedMomentIds.add(moment.id); }
    });
    try {
      if (wasSaved) {
        await client.from('moment_bookmarks').delete()
          .eq('moment_id', moment.id).eq('user_id', user.id);
      } else {
        await client.from('moment_bookmarks').upsert({
          'moment_id': moment.id, 'user_id': user.id,
        }, onConflict: 'moment_id,user_id', ignoreDuplicates: true);
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          if (wasSaved) { _bookmarkedMomentIds.add(moment.id); }
          else { _bookmarkedMomentIds.remove(moment.id); }
        });
        _notice('تعذر تحديث المحفوظات: $error');
      }
    }
  }

  Future<void> _muteMomentAuthor(_Moment moment) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null || user.id == moment.userId) return;
    try {
      await client.from('moment_mutes').upsert({
        'user_id': user.id,
        'muted_user_id': moment.userId,
      }, onConflict: 'user_id,muted_user_id', ignoreDuplicates: true);
      if (mounted) {
        _notice('تم إخفاء لحظات هذا العضو من صفحتك.');
        await _refresh();
      }
    } catch (error) {
      if (mounted) _notice('تعذر إخفاء العضو: $error');
    }
  }

  Future<void> _reportMoment(_Moment moment) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    if (user == null || user.id == moment.userId) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surfaceDeep,
        title: const Text('الإبلاغ عن اللحظة', style: TextStyle(color: HamsatColors.gold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final item in const <String, String>{
              'spam': 'محتوى مزعج أو غير مرغوب',
              'harassment': 'إساءة أو مضايقة',
              'inappropriate': 'محتوى غير مناسب',
              'other': 'سبب آخر',
            }.entries)
              ListTile(
                title: Text(item.value, style: const TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(dialogContext, item.key),
              ),
          ],
        ),
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await client.from('moment_reports').insert({
        'moment_id': moment.id,
        'reporter_id': user.id,
        'reported_user_id': moment.userId,
        'reason': reason,
      });
      if (mounted) _notice('تم إرسال البلاغ للمراجعة.');
    } catch (error) {
      if (mounted) _notice('تعذر إرسال البلاغ: $error');
    }
  }

  Future<void> _openComments(_Moment moment) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatColors.surfaceDeep,
      builder: (_) => HamsatMomentCommentsSheet(momentId: moment.id, canComment: moment.canComment),
    );
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: HamsatColors.background,
      appBar: AppBar(
        backgroundColor: HamsatColors.background,
        foregroundColor: HamsatColors.gold,
        title: Text(widget.hashtag != null ? '#${widget.hashtag!.replaceFirst(RegExp(r'^#'), '')}' : widget.profileId != null ? 'لحظات العضو' : 'لحظات همسات'),
      ),
      body: RefreshIndicator(
        color: HamsatColors.gold,
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            if (widget.profileId == null && widget.hashtag == null) ...[
              _composerCard(),
              const SizedBox(height: 14),
              _feedTabs(),
              const SizedBox(height: 10),
              _categoryPicker(),
              const SizedBox(height: 18),
            ],
            FutureBuilder<List<_Moment>>(
              future: _feed,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: CircularProgressIndicator(color: HamsatColors.gold)),
                  );
                }
                if (snapshot.hasError) {
                  return _emptyState('تعذر تحميل اللحظات', 'اسحبي للأسفل للمحاولة مجدداً.');
                }
                final moments = snapshot.data ?? [];
                if (moments.isEmpty) {
                  return _emptyState('لا توجد لحظات بعد', 'كوني أول من يشارك لحظة مع المجتمع.');
                }
                return Column(
                  children: moments.map((moment) => Padding(
                    padding: const EdgeInsets.only(bottom: 13),
                    child: _momentCard(moment),
                  )).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _feedTabs() => SizedBox(
    height: 40,
    child: Row(children: [
      for (final tab in const {'trending': 'رائج', 'latest': 'الأحدث', 'following': 'متابعة'}.entries)
        Expanded(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: ChoiceChip(
            label: Center(child: Text(tab.value)),
            selected: _selectedTab == tab.key,
            onSelected: (_) => setState(() { _selectedTab = tab.key; _feed = _loadFeed(); }),
            selectedColor: HamsatColors.gold,
            backgroundColor: HamsatColors.surface,
            labelStyle: TextStyle(color: _selectedTab == tab.key ? const Color(0xFF171109) : HamsatColors.gold, fontWeight: FontWeight.w700, fontSize: 11),
            side: BorderSide(color: HamsatColors.gold.withValues(alpha: .28)),
          ),
        )),
    ]),
  );

  Widget _categoryPicker() => SizedBox(
    height: 39,
    child: ListView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      children: _categories.entries.map((entry) {
        final selected = _selectedCategory == entry.key;
        return Padding(
          padding: const EdgeInsets.only(left: 7),
          child: ChoiceChip(
            label: Text(entry.value),
            selected: selected,
            onSelected: (_) {
              setState(() {
                _selectedCategory = entry.key;
                _feed = _loadFeed();
              });
            },
            selectedColor: HamsatColors.gold,
            backgroundColor: HamsatColors.surface,
            labelStyle: TextStyle(
              color: selected ? const Color(0xFF171109) : HamsatColors.gold,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
            side: BorderSide(color: HamsatColors.gold.withValues(alpha: .28)),
          ),
        );
      }).toList(),
    ),
  );

  Widget _composerCard() => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .24)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('شاركي لحظتك', textDirection: TextDirection.rtl,
            style: TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        TextField(
          controller: _composer,
          maxLength: 500,
          maxLines: 3,
          minLines: 2,
          textDirection: TextDirection.rtl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'بماذا تفكرين اليوم؟',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: .45)),
            filled: true,
            fillColor: HamsatColors.surfaceDeep,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13)),
          ),
        ),
        if (_pickedVideo != null) ...[
          const SizedBox(height: 9),
          Container(
            height: 105, decoration: BoxDecoration(
              color: HamsatColors.surfaceDeep, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.videocam_rounded, color: HamsatColors.gold, size: 30),
              const SizedBox(width: 9),
              Flexible(child: Text(_pickedVideo!.name, maxLines: 2, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFF4E7CC)))),
            ]),
          ),
          Align(alignment: Alignment.centerRight, child: TextButton.icon(
            onPressed: () => setState(() => _pickedVideo = null),
            icon: const Icon(Icons.close, size: 16), label: const Text('إزالة الفيديو'))),
        ],
        if (_pickedImage != null) ...[
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(File(_pickedImage!.path), height: 150,
              width: double.infinity, fit: BoxFit.cover),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => setState(() => _pickedImage = null),
              icon: const Icon(Icons.close, size: 16),
              label: const Text('إزالة الصورة'),
            ),
          ),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _selectedVisibility,
            decoration: const InputDecoration(labelText: 'من يستطيع مشاهدة اللحظة؟'),
            dropdownColor: HamsatColors.surfaceDeep,
            items: const [DropdownMenuItem(value: 'public', child: Text('الجميع')), DropdownMenuItem(value: 'followers', child: Text('المتابعون')), DropdownMenuItem(value: 'friends', child: Text('الأصدقاء')), DropdownMenuItem(value: 'private', child: Text('أنا فقط'))],
            onChanged: _publishing ? null : (value) => setState(() => _selectedVisibility = value ?? 'public'),
          )),
          const SizedBox(width: 8),
          Expanded(child: DropdownButtonFormField<String>(
            value: _selectedCommentPolicy,
            decoration: const InputDecoration(labelText: 'من يستطيع التعليق؟'),
            dropdownColor: HamsatColors.surfaceDeep,
            items: const [DropdownMenuItem(value: 'everyone', child: Text('الجميع')), DropdownMenuItem(value: 'followers', child: Text('المتابعون')), DropdownMenuItem(value: 'friends', child: Text('الأصدقاء')), DropdownMenuItem(value: 'disabled', child: Text('إيقاف التعليقات'))],
            onChanged: _publishing ? null : (value) => setState(() => _selectedCommentPolicy = value ?? 'everyone'),
          )),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          OutlinedButton.icon(
            onPressed: _publishing ? null : _pickImage,
            icon: const Icon(Icons.image_outlined),
            label: const Text('إرفاق صورة'),
            style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
          ),
          const SizedBox(width: 6),
          OutlinedButton.icon(
            onPressed: _publishing ? null : _pickVideo,
            icon: const Icon(Icons.videocam_outlined),
            label: const Text('فيديو'),
            style: OutlinedButton.styleFrom(foregroundColor: HamsatColors.gold),
          ),
          const Spacer(),
          FilledButton.icon(
            onPressed: _publishing ? null : _publish,
            icon: _publishing
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded, size: 17),
            label: const Text('نشر اللحظة'),
            style: FilledButton.styleFrom(
              backgroundColor: HamsatColors.gold,
              foregroundColor: const Color(0xFF171109),
            ),
          ),
        ]),
      ],
    ),
  );

  Widget _buildMomentBody(String body) {
    final expression = RegExp(r'#([A-Za-z0-9_\u0600-\u06FF]{1,64})');
    final spans = <InlineSpan>[];
    var cursor = 0;
    for (final match in expression.allMatches(body)) {
      if (match.start > cursor) spans.add(TextSpan(text: body.substring(cursor, match.start)));
      final tag = match.group(1)!;
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => HamsatMomentsScreen(session: widget.session, hashtag: tag),
          )),
          child: Text(match.group(0)!, style: const TextStyle(
            color: HamsatColors.gold, fontWeight: FontWeight.w800,
          )),
        ),
      ));
      cursor = match.end;
    }
    if (cursor < body.length) spans.add(TextSpan(text: body.substring(cursor)));
    return RichText(
      textDirection: TextDirection.rtl,
      text: TextSpan(
        style: const TextStyle(color: Color(0xFFE9DFC9), height: 1.6, fontSize: 14),
        children: spans,
      ),
    );
  }

  Widget _momentCard(_Moment moment) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 19,
              backgroundColor: HamsatColors.scaffoldTop,
              backgroundImage: moment.avatarUrl != null ? NetworkImage(moment.avatarUrl!) : null,
              child: moment.avatarUrl == null
                  ? const Icon(Icons.person_rounded, color: HamsatColors.gold)
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(moment.displayName, style: const TextStyle(
                  color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700,
                )),
                Text(
                  moment.handle.isEmpty ? _dateLabel(moment.createdAt) : '@${moment.handle} · ${_dateLabel(moment.createdAt)}',
                  style: TextStyle(color: Colors.white.withValues(alpha: .48), fontSize: 10),
                ),
              ]),
            ),
            if (HamsatSupabase.client.auth.currentUser?.id != moment.userId)
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: HamsatColors.gold),
                color: HamsatColors.surfaceDeep,
                onSelected: (value) {
                  if (value == 'mute') _muteMomentAuthor(moment);
                  if (value == 'report') _reportMoment(moment);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'mute', child: Text('إخفاء لحظات هذا العضو')),
                  PopupMenuItem(value: 'report', child: Text('الإبلاغ عن اللحظة')),
                ],
              ),
          ],
        ),
        if (moment.body.isNotEmpty) ...[
          const SizedBox(height: 13),
          _buildMomentBody(moment.body),
        ],
        if (moment.videoUrl != null && moment.videoUrl!.isNotEmpty) ...[
          const SizedBox(height: 12),
          _MomentVideoPlayer(url: moment.videoUrl!),
        ],
        if (moment.imageUrl != null && moment.imageUrl!.isNotEmpty) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: SizedBox(
              width: double.infinity,
              height: 220,
              child: Image.network(
                moment.imageUrl!,
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                errorBuilder: (_, __, ___) => const ColoredBox(
                  color: HamsatColors.surfaceDeep,
                  child: Center(
                    child: Icon(Icons.broken_image_outlined, color: HamsatColors.gold),
                  ),
                ),
              ),
            ),
          ),
        ],
        const SizedBox(height: 10),
        Row(children: [
          TextButton.icon(
            onPressed: () => _toggleLike(moment),
            icon: Icon(moment.likedByMe ? Icons.favorite : Icons.favorite_border,
              color: moment.likedByMe ? Colors.redAccent : HamsatColors.gold, size: 19),
            label: Text('${moment.likesCount + (moment.likedByMe != _likedMomentIds.contains(moment.id) ? (_likedMomentIds.contains(moment.id) ? 1 : -1) : 0)}',
              style: const TextStyle(color: Color(0xFFE9DFC9))),
          ),
          TextButton.icon(
            onPressed: () => _toggleBookmark(moment),
            icon: Icon(_bookmarkedMomentIds.contains(moment.id) ? Icons.bookmark : Icons.bookmark_border,
              color: HamsatColors.gold, size: 19),
            label: Text(_bookmarkedMomentIds.contains(moment.id) ? 'محفوظة' : 'حفظ',
              style: const TextStyle(color: Color(0xFFE9DFC9))),
          ),
          TextButton.icon(
            onPressed: moment.canComment ? () => _openComments(moment) : null,
            icon: const Icon(Icons.mode_comment_outlined, color: HamsatColors.gold, size: 18),
            label: const Text('التعليقات', style: TextStyle(color: Color(0xFFE9DFC9))),
          ),
        ]),
      ],
    ),
  );

  Widget _emptyState(String title, String detail) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 42),
    child: Column(children: [
      const Icon(Icons.auto_awesome_rounded, color: HamsatColors.gold, size: 38),
      const SizedBox(height: 12),
      Text(title, style: const TextStyle(color: Color(0xFFF4E7CC), fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      Text(detail, textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white.withValues(alpha: .52), fontSize: 12)),
    ]),
  );

  String _dateLabel(DateTime date) {
    final delta = DateTime.now().difference(date);
    if (delta.inMinutes < 1) return 'الآن';
    if (delta.inHours < 1) return 'منذ ${delta.inMinutes} د';
    if (delta.inDays < 1) return 'منذ ${delta.inHours} س';
    return 'منذ ${delta.inDays} يوم';
  }
}


class _MomentVideoPlayer extends StatefulWidget {
  const _MomentVideoPlayer({required this.url});
  final String url;

  @override
  State<_MomentVideoPlayer> createState() => _MomentVideoPlayerState();
}

class _MomentVideoPlayerState extends State<_MomentVideoPlayer> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialized;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _initialized = _controller.initialize().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(13),
    child: FutureBuilder<void>(
      future: _initialized,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done || !_controller.value.isInitialized) {
          return const SizedBox(height: 190, child: Center(
            child: CircularProgressIndicator(color: HamsatColors.gold)));
        }
        return AspectRatio(
          aspectRatio: _controller.value.aspectRatio,
          child: Stack(alignment: Alignment.center, children: [
            VideoPlayer(_controller),
            IconButton.filled(
              onPressed: () => setState(() {
                _controller.value.isPlaying ? _controller.pause() : _controller.play();
              }),
              icon: Icon(_controller.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: .58),
                foregroundColor: HamsatColors.gold,
              ),
            ),
            Positioned(
              left: 8, right: 8, bottom: 8,
              child: VideoProgressIndicator(_controller, allowScrubbing: true,
                colors: const VideoProgressColors(playedColor: HamsatColors.gold,
                  bufferedColor: Colors.white38, backgroundColor: Colors.white12)),
            ),
          ]),
        );
      },
    ),
  );
}

class _Moment {
  const _Moment({
    required this.id,
    required this.userId,
    required this.body,
    required this.imageUrl,
    required this.videoUrl,
    required this.createdAt,
    required this.displayName,
    required this.handle,
    required this.avatarUrl,
    required this.likesCount,
    required this.likedByMe,
    required this.canComment,
  });

  final String id, userId, body, displayName, handle;
  final String? imageUrl, videoUrl, avatarUrl;
  final DateTime createdAt;
  final int likesCount;
  final bool likedByMe, canComment;
}

class HamsatMomentCommentsSheet extends StatefulWidget {
  const HamsatMomentCommentsSheet({super.key, required this.momentId, this.canComment = true});
  final String momentId;
  final bool canComment;

  @override
  State<HamsatMomentCommentsSheet> createState() => _HamsatMomentCommentsSheetState();
}

class _HamsatMomentCommentsSheetState extends State<HamsatMomentCommentsSheet> {
  final _comment = TextEditingController();
  late Future<List<Map<String, dynamic>>> _comments;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _comments = _loadComments();
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _loadComments() async {
    final client = HamsatSupabase.client;
    final rows = List<Map<String, dynamic>>.from(await client
      .from('moment_comments')
      .select('id,user_id,body,created_at')
      .eq('moment_id', widget.momentId)
      .order('created_at', ascending: true)
      .limit(100));
    final ids = rows.map((r) => r['user_id'].toString()).toSet().toList();
    final profiles = ids.isEmpty ? <Map<String, dynamic>>[] :
      List<Map<String, dynamic>>.from(await client.from('profiles')
        .select('id,display_name,avatar_url')
        .inFilter('id', ids));
    final byId = {for (final p in profiles) p['id'].toString(): p};
    return rows.map((r) => {...r, 'profile': byId[r['user_id'].toString()]}).toList();
  }

  Future<void> _reportComment(Map<String, dynamic> row) async {
    final client = HamsatSupabase.client;
    final user = client.auth.currentUser;
    final reportedUserId = row['user_id']?.toString();
    if (user == null || reportedUserId == null || reportedUserId == user.id) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: HamsatColors.surfaceDeep,
        title: const Text('الإبلاغ عن التعليق', style: TextStyle(color: HamsatColors.gold)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          for (final item in const <String, String>{
            'spam': 'محتوى مزعج أو غير مرغوب',
            'harassment': 'إساءة أو مضايقة',
            'inappropriate': 'محتوى غير مناسب',
            'other': 'سبب آخر',
          }.entries)
            ListTile(
              title: Text(item.value, style: const TextStyle(color: Colors.white)),
              onTap: () => Navigator.pop(dialogContext, item.key),
            ),
        ]),
      ),
    );
    if (reason == null || !mounted) return;
    try {
      await client.from('moment_comment_reports').insert({
        'comment_id': row['id'],
        'reporter_id': user.id,
        'reported_user_id': reportedUserId,
        'reason': reason,
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إرسال بلاغ التعليق للمراجعة.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال البلاغ: $error')));
    }
  }

  Future<void> _send() async {
    final body = _comment.text.trim();
    final user = HamsatSupabase.client.auth.currentUser;
    if (body.isEmpty || user == null || _sending) return;
    if (body.length > 500) return;
    setState(() => _sending = true);
    try {
      await HamsatSupabase.client.from('moment_comments').insert({
        'moment_id': widget.momentId,
        'user_id': user.id,
        'body': body,
      });
      _comment.clear();
      final next = _loadComments();
      setState(() => _comments = next);
      await next;
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر إرسال التعليق: $error')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SizedBox(
      height: MediaQuery.of(context).size.height * .72,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            const Expanded(child: Text('تعليقات اللحظة', style: TextStyle(
              color: HamsatColors.gold, fontWeight: FontWeight.w800, fontSize: 17))),
            IconButton(onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close, color: Colors.white70)),
          ]),
        ),
        Expanded(child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _comments,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator(color: HamsatColors.gold));
            }
            if (snapshot.hasError) {
              return Center(child: Text('تعذر تحميل التعليقات: ${snapshot.error}',
                style: const TextStyle(color: Colors.white70)));
            }
            final rows = snapshot.data ?? [];
            if (rows.isEmpty) return const Center(child: Text('لا توجد تعليقات بعد',
              style: TextStyle(color: Colors.white54)));
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: rows.length,
              itemBuilder: (context, index) {
                final row = rows[index];
                final profile = row['profile'] as Map<String, dynamic>?;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: HamsatColors.scaffoldTop,
                    backgroundImage: profile?['avatar_url'] != null
                      ? NetworkImage(profile!['avatar_url'].toString()) : null,
                    child: profile?['avatar_url'] == null
                      ? const Icon(Icons.person, color: HamsatColors.gold) : null,
                  ),
                  title: Text((profile?['display_name'] ?? 'عضو').toString(),
                    style: const TextStyle(color: Color(0xFFF4E7CC))),
                  subtitle: Text(row['body'].toString(),
                    style: const TextStyle(color: Colors.white70)),
                  trailing: row['user_id']?.toString() == HamsatSupabase.client.auth.currentUser?.id
                      ? null
                      : IconButton(
                          tooltip: 'الإبلاغ عن التعليق',
                          onPressed: () => _reportComment(row),
                          icon: const Icon(Icons.flag_outlined, color: HamsatColors.gold, size: 19),
                        ),
                );
              },
            );
          },
        )),
        if (widget.canComment) Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
          child: Row(children: [
            Expanded(child: TextField(
              controller: _comment,
              maxLength: 500,
              maxLines: 2,
              textDirection: TextDirection.rtl,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                hintText: 'اكتبي تعليقك...',
                counterText: '',
              ),
            )),
            IconButton(
              onPressed: _sending ? null : _send,
              icon: _sending
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: HamsatColors.gold))
                : const Icon(Icons.send_rounded, color: HamsatColors.gold),
            ),
          ]),
        ),
      ]),
    ),
  );
}
