import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
import '../../services/hamsat_supabase.dart';

class MomentsScreen extends StatefulWidget {
  const MomentsScreen({super.key});
  @override
  State<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends State<MomentsScreen> {
  final _client = HamsatSupabase.client;
  final _picker = ImagePicker();
  Map<String, String> get _categories {
    final l = AppLocalizations.of(context)!;
    return {
      'all': l.categoryAll,
      'entertainment': l.categoryEntertainment,
      'daily': l.categoryDaily,
      'travel': l.categoryTravel,
      'music': l.categoryMusic,
      'love': l.categoryLove,
      'humor': l.categoryHumor,
      'gaming': l.categoryGaming,
      'other': l.categoryOther,
    };
  }

  Map<String, String> get _tabs {
    final l = AppLocalizations.of(context)!;
    return {
      'trending': l.tabTrending,
      'latest': l.tabLatest,
      'following': l.tabFollowing,
      'saved': l.tabSaved,
    };
  }

  String _tab = 'trending';
  String _category = 'all';
  List<Map<String, dynamic>> _moments = [];
  bool _loading = true;
  bool _publishing = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _nextOffset = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool append = false}) async {
    final l = AppLocalizations.of(context)!;
    if (mounted)
      setState(() {
        if (append) {
          _loadingMore = true;
        } else {
          _loading = true;
          _error = null;
          _hasMore = true;
          _nextOffset = 0;
        }
      });
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw AuthException(l.signInRequired);
      List<String>? followingIds;
      List<String>? savedIds;
      if (_tab == 'saved') {
        final saved = await _client
            .from('moment_bookmarks')
            .select('moment_id')
            .eq('user_id', user.id);
        savedIds = saved.map((row) => row['moment_id'].toString()).toList();
        if (savedIds.isEmpty) {
          if (mounted)
            setState(() {
              _moments = [];
              _loading = false;
              _loadingMore = false;
              _hasMore = false;
            });
          return;
        }
      }
      if (_tab == 'following') {
        final follows = await _client
            .from('user_follows')
            .select('followed_id')
            .eq('follower_id', user.id);
        followingIds = follows
            .map((row) => row['followed_id'].toString())
            .toList();
        if (followingIds.isEmpty) {
          if (mounted)
            setState(() {
              _moments = [];
              _loading = false;
              _loadingMore = false;
              _hasMore = false;
            });
          return;
        }
      }
      dynamic query = _client.from('moments').select('*');
      if (_category != 'all') query = query.eq('category', _category);
      if (followingIds != null) query = query.inFilter('user_id', followingIds);
      if (savedIds != null) query = query.inFilter('id', savedIds);
      final int offset = _nextOffset;
      final rows = await query
          .order('created_at', ascending: false)
          .range(offset, offset + 59);
      final int pageLength = (rows.length as num).toInt();
      final pageHasMore = pageLength == 60;
      _nextOffset = offset + pageLength;
      if (rows.isNotEmpty) {
        try {
          await _client.rpc(
            'record_moment_views',
            params: {
              'p_moment_ids': rows.map((row) => row['id']).take(50).toList(),
            },
          );
        } catch (_) {}
      }
      final mutedRows = await _client
          .from('moment_mutes')
          .select('muted_user_id')
          .eq('user_id', user.id);
      final mutedIds = mutedRows
          .map((row) => row['muted_user_id'].toString())
          .toSet();
      final visible = rows
          .cast<Map<String, dynamic>>()
          .where((row) => !mutedIds.contains(row['user_id'].toString()))
          .toList();
      if (visible.isEmpty) {
        if (mounted)
          setState(() {
            if (!append) _moments = [];
            _loading = false;
            _loadingMore = false;
            _hasMore = pageHasMore;
          });
        if (pageHasMore && mounted) await _load(append: true);
        return;
      }
      final momentIds = visible.map((row) => row['id']).toList();
      final userIds = visible
          .map((row) => row['user_id'].toString())
          .toSet()
          .toList();
      final result = await Future.wait<dynamic>([
        _client
            .from('profiles')
            .select('id,display_name,handle,avatar_url')
            .inFilter('id', userIds)
            .then((value) => value),
        _client
            .from('moment_likes')
            .select('moment_id,user_id')
            .inFilter('moment_id', momentIds)
            .then((value) => value),
        _client
            .from('moment_comments')
            .select('id,moment_id,user_id,body,created_at')
            .inFilter('moment_id', momentIds)
            .order('created_at')
            .then((value) => value),
        _client
            .from('moment_bookmarks')
            .select('moment_id')
            .eq('user_id', user.id)
            .inFilter('moment_id', momentIds)
            .then((value) => value),
      ]);
      final profiles = (result[0] as List).cast<Map<String, dynamic>>();
      final likes = (result[1] as List).cast<Map<String, dynamic>>();
      final comments = (result[2] as List).cast<Map<String, dynamic>>();
      final bookmarks = (result[3] as List).cast<Map<String, dynamic>>();
      final profileMap = {
        for (final row in profiles) row['id'].toString(): row,
      };
      final commentUserIds = comments
          .map((row) => row['user_id'].toString())
          .toSet()
          .toList();
      final commentProfiles = commentUserIds.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('profiles')
                    .select('id,display_name,avatar_url')
                    .inFilter('id', commentUserIds))
                .cast<Map<String, dynamic>>();
      final commentProfileMap = {
        for (final row in commentProfiles) row['id'].toString(): row,
      };
      final bookmarkIds = bookmarks
          .map((row) => row['moment_id'].toString())
          .toSet();
      final mapped = <Map<String, dynamic>>[];
      for (final row in visible) {
        final id = row['id'].toString();
        final ownLikes = likes
            .where((item) => item['moment_id'].toString() == id)
            .toList();
        final ownComments = comments
            .where((item) => item['moment_id'].toString() == id)
            .map(
              (item) => {
                ...item,
                'profile':
                    commentProfileMap[item['user_id'].toString()] ??
                    const <String, dynamic>{},
              },
            )
            .toList();
        bool canComment =
            (row['comment_policy'] ?? 'everyone') == 'everyone' ||
            row['user_id'] == user.id;
        try {
          canComment =
              await _client.rpc(
                'hamsat_can_comment_on_moment',
                params: {'p_moment_id': row['id'], 'p_user_id': user.id},
              ) ==
              true;
        } catch (_) {}
        mapped.add({
          ...row,
          'profile':
              profileMap[row['user_id'].toString()] ??
              const <String, dynamic>{},
          'likes_count': ownLikes.length,
          'liked_by_me': ownLikes.any((item) => item['user_id'] == user.id),
          'comments': ownComments,
          'bookmarked_by_me': bookmarkIds.contains(id),
          'can_comment': canComment,
        });
      }
      if (_tab == 'trending') {
        mapped.sort((a, b) {
          final likesOrder = b['likes_count'].compareTo(a['likes_count']);
          return likesOrder != 0
              ? likesOrder
              : (b['created_at'] ?? '').toString().compareTo(
                  (a['created_at'] ?? '').toString(),
                );
        });
      }
      if (mounted)
        setState(() {
          _moments = append ? [..._moments, ...mapped] : mapped;
          _loading = false;
          _loadingMore = false;
          _hasMore = pageHasMore;
        });
    } catch (error) {
      if (mounted)
        setState(() {
          _loading = false;
          _loadingMore = false;
          _error = error.toString();
        });
    }
  }

  Future<Map<String, dynamic>?> _compose() async {
    final l = AppLocalizations.of(context)!;
    final body = TextEditingController();
    final location = TextEditingController();
    XFile? media;
    var visibility = 'public';
    var commentPolicy = 'everyone';
    var category = 'all';
    final data = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatApp.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refresh) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            18,
            18,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.newMoment,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: body,
                  maxLength: 500,
                  maxLines: 4,
                  decoration: InputDecoration(hintText: l.momentBodyHint),
                ),
                TextField(
                  controller: location,
                  maxLength: 120,
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.location_on_outlined),
                    labelText: l.optionalLocation,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await _picker.pickMedia();
                    if (picked == null) return;
                    final ext = picked.name.split('.').last.toLowerCase();
                    final isVideo = ['mp4', 'webm', 'mov'].contains(ext);
                    final valid =
                        isVideo || ['jpg', 'jpeg', 'png', 'webp'].contains(ext);
                    if (!valid) {
                      if (sheetContext.mounted)
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(content: Text(l.supportedMediaFormats)),
                        );
                      return;
                    }
                    final bytes = await picked.length();
                    if (bytes > (isVideo ? 50 : 5) * 1024 * 1024) {
                      if (sheetContext.mounted)
                        ScaffoldMessenger.of(sheetContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              isVideo ? l.videoTooLarge : l.imageTooLarge,
                            ),
                          ),
                        );
                      return;
                    }
                    refresh(() => media = picked);
                  },
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    media == null
                        ? l.addPhotoOrVideo
                        : l.selectedMediaPrefix + media!.name,
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: visibility,
                  decoration: InputDecoration(labelText: l.whoCanView),
                  items: [
                    DropdownMenuItem(
                      value: 'public',
                      child: Text(l.audienceEveryone),
                    ),
                    DropdownMenuItem(
                      value: 'followers',
                      child: Text(l.audienceFollowers),
                    ),
                    DropdownMenuItem(
                      value: 'friends',
                      child: Text(l.audienceFriends),
                    ),
                    DropdownMenuItem(
                      value: 'private',
                      child: Text(l.audiencePrivate),
                    ),
                  ],
                  onChanged: (value) =>
                      refresh(() => visibility = value ?? 'public'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: commentPolicy,
                  decoration: InputDecoration(labelText: l.commentsLabel),
                  items: [
                    DropdownMenuItem(
                      value: 'everyone',
                      child: Text(l.audienceEveryone),
                    ),
                    DropdownMenuItem(
                      value: 'followers',
                      child: Text(l.audienceFollowers),
                    ),
                    DropdownMenuItem(
                      value: 'friends',
                      child: Text(l.audienceFriends),
                    ),
                    DropdownMenuItem(
                      value: 'disabled',
                      child: Text(l.commentsDisabled),
                    ),
                  ],
                  onChanged: (value) =>
                      refresh(() => commentPolicy = value ?? 'everyone'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: InputDecoration(labelText: l.categoryLabel),
                  items: _categories.entries
                      .map(
                        (entry) => DropdownMenuItem(
                          value: entry.key,
                          child: Text(entry.value),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      refresh(() => category = value ?? 'all'),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    if (body.text.trim().isEmpty && media == null) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(l.addTextOrMedia)));
                      return;
                    }
                    Navigator.pop(context, {
                      'body': body.text.trim(),
                      'location': location.text.trim(),
                      'media': media,
                      'visibility': visibility,
                      'comment_policy': commentPolicy,
                      'category': category,
                    });
                  },
                  icon: const Icon(Icons.send),
                  label: Text(l.continuePublishing),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    body.dispose();
    location.dispose();
    return data;
  }

  Future<void> _create() async {
    final l = AppLocalizations.of(context)!;
    if (_publishing) return;
    final data = await _compose();
    if (data == null) return;
    setState(() => _publishing = true);
    try {
      final user = _client.auth.currentUser;
      if (user == null) throw AuthException(l.signInRequired);
      String? imageUrl;
      String? videoUrl;
      final media = data['media'] as XFile?;
      if (media != null) {
        final ext = media.name.split('.').last.toLowerCase();
        final isVideo = ['mp4', 'webm', 'mov'].contains(ext);
        final mime = switch (ext) {
          'jpg' || 'jpeg' => 'image/jpeg',
          'png' => 'image/png',
          'webp' => 'image/webp',
          'mp4' => 'video/mp4',
          'webm' => 'video/webm',
          'mov' => 'video/quicktime',
          _ => throw AuthException(l.unsupportedFileFormat),
        };
        final path =
            user.id +
            '/moments/' +
            DateTime.now().microsecondsSinceEpoch.toString() +
            '.' +
            ext;
        await _client.storage
            .from('hamsat-media')
            .uploadBinary(
              path,
              await media.readAsBytes(),
              fileOptions: FileOptions(contentType: mime, upsert: false),
            );
        final url = _client.storage.from('hamsat-media').getPublicUrl(path);
        if (isVideo) {
          videoUrl = url;
        } else {
          imageUrl = url;
        }
      }
      await _client.from('moments').insert({
        'user_id': user.id,
        'body': data['body'],
        'image_url': imageUrl,
        'video_url': videoUrl,
        'location': (data['location'] as String).isEmpty
            ? null
            : data['location'],
        'visibility': data['visibility'],
        'comment_policy': data['comment_policy'],
        'category': data['category'],
      });
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.momentPublished)));
        await _load();
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  Future<void> _toggleLike(Map<String, dynamic> moment) async {
    final userId = _client.auth.currentUser?.id;
    try {
      if (moment['liked_by_me'] == true) {
        await _client
            .from('moment_likes')
            .delete()
            .eq('moment_id', moment['id'])
            .eq('user_id', userId ?? '');
      } else {
        await _client.from('moment_likes').insert({
          'moment_id': moment['id'],
          'user_id': userId,
        });
      }
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _bookmark(Map<String, dynamic> moment) async {
    try {
      if (moment['bookmarked_by_me'] == true) {
        await _client
            .from('moment_bookmarks')
            .delete()
            .eq('moment_id', moment['id'])
            .eq('user_id', _client.auth.currentUser?.id ?? '');
      } else {
        await _client
            .from('moment_bookmarks')
            .upsert(
              {
                'moment_id': moment['id'],
                'user_id': _client.auth.currentUser?.id,
              },
              onConflict: 'moment_id,user_id',
              ignoreDuplicates: true,
            );
      }
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _comment(Map<String, dynamic> moment) async {
    final l = AppLocalizations.of(context)!;
    final controller = TextEditingController();
    final body = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.addComment),
        content: TextField(
          controller: controller,
          maxLength: 500,
          maxLines: 3,
          decoration: InputDecoration(hintText: l.writeComment),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(AppLocalizations.of(context)!.sendAction),
          ),
        ],
      ),
    );
    controller.dispose();
    if ((body ?? '').isEmpty) return;
    try {
      final allowed = await _client.rpc(
        'hamsat_can_comment_on_moment',
        params: {
          'p_moment_id': moment['id'],
          'p_user_id': _client.auth.currentUser?.id,
        },
      );
      if (allowed != true) throw AuthException(l.commentsUnavailable);
      await _client.from('moment_comments').insert({
        'moment_id': moment['id'],
        'user_id': _client.auth.currentUser?.id,
        'body': body,
      });
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _options(Map<String, dynamic> moment) async {
    final l = AppLocalizations.of(context)!;
    final own = moment['user_id'] == _client.auth.currentUser?.id;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: HamsatApp.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (own) ...[
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(l.editText),
                onTap: () => Navigator.pop(context, 'edit'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
                title: Text(l.deleteMoment),
                onTap: () => Navigator.pop(context, 'delete'),
              ),
            ] else ...[
              ListTile(
                leading: const Icon(Icons.person_off_outlined),
                title: Text(l.hideMemberMoments),
                onTap: () => Navigator.pop(context, 'mute'),
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(l.reportMoment),
                onTap: () => Navigator.pop(context, 'report'),
              ),
            ],
          ],
        ),
      ),
    );
    if (choice == null) return;
    try {
      if (choice == 'delete') {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(l.deleteMomentConfirm),
            content: Text(l.deleteMomentBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('حذف'),
              ),
            ],
          ),
        );
        if (confirm != true) return;
        await _client
            .from('moments')
            .delete()
            .eq('id', moment['id'])
            .eq('user_id', _client.auth.currentUser?.id ?? '');
      } else if (choice == 'mute') {
        await _client
            .from('moment_mutes')
            .upsert(
              {
                'user_id': _client.auth.currentUser?.id,
                'muted_user_id': moment['user_id'],
              },
              onConflict: 'user_id,muted_user_id',
              ignoreDuplicates: true,
            );
      } else if (choice == 'report') {
        await _client.from('moment_reports').insert({
          'moment_id': moment['id'],
          'reporter_id': _client.auth.currentUser?.id,
          'reported_user_id': moment['user_id'],
          'reason': 'other',
          'details': l.reportFlutterDetails,
        });
      } else if (choice == 'edit') {
        final controller = TextEditingController(
          text: moment['body']?.toString() ?? '',
        );
        var visibility = moment['visibility']?.toString() ?? 'public';
        var commentPolicy =
            moment['comment_policy']?.toString() ?? 'everyone';
        final edited = await showDialog<Map<String, String>>(
          context: context,
          builder: (dialogContext) => StatefulBuilder(
            builder: (context, refreshDialog) => AlertDialog(
              title: Text(l.editMoment),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: controller,
                      maxLength: 500,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: visibility,
                      decoration: InputDecoration(labelText: l.whoCanView),
                      items: [
                        DropdownMenuItem(
                          value: 'public',
                          child: Text(l.audienceEveryone),
                        ),
                        DropdownMenuItem(
                          value: 'followers',
                          child: Text(l.audienceFollowers),
                        ),
                        DropdownMenuItem(
                          value: 'friends',
                          child: Text(l.audienceFriends),
                        ),
                        DropdownMenuItem(
                          value: 'private',
                          child: Text(l.audiencePrivate),
                        ),
                      ],
                      onChanged: (value) => refreshDialog(
                        () => visibility = value ?? 'public',
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: commentPolicy,
                      decoration: InputDecoration(labelText: l.commentsLabel),
                      items: [
                        DropdownMenuItem(
                          value: 'everyone',
                          child: Text(l.audienceEveryone),
                        ),
                        DropdownMenuItem(
                          value: 'followers',
                          child: Text(l.audienceFollowers),
                        ),
                        DropdownMenuItem(
                          value: 'friends',
                          child: Text(l.audienceFriends),
                        ),
                        DropdownMenuItem(
                          value: 'disabled',
                          child: Text(l.commentsDisabled),
                        ),
                      ],
                      onChanged: (value) => refreshDialog(
                        () => commentPolicy = value ?? 'everyone',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(dialogContext, {
                    'body': controller.text.trim(),
                    'visibility': visibility,
                    'comment_policy': commentPolicy,
                  }),
                  child: const Text('حفظ'),
                ),
              ],
            ),
          ),
        );
        controller.dispose();
        if (edited == null) return;
        await _client
            .from('moments')
            .update({
              'body': edited['body'],
              'visibility': edited['visibility'],
              'comment_policy': edited['comment_policy'],
              'is_edited': true,
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            })
            .eq('id', moment['id'])
            .eq('user_id', _client.auth.currentUser?.id ?? '');
      }
      await _load();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(AppLocalizations.of(context)!.momentsTitle),
      actions: [
        IconButton(
          onPressed: _load,
          tooltip: AppLocalizations.of(context)!.refresh,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      backgroundColor: HamsatApp.gold,
      foregroundColor: Colors.black,
      onPressed: _publishing ? null : _create,
      child: _publishing
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.black,
              ),
            )
          : const Icon(Icons.add),
    ),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Row(
            children: _tabs.entries
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(entry.value),
                      selected: _tab == entry.key,
                      selectedColor: HamsatApp.gold,
                      labelStyle: TextStyle(
                        color: _tab == entry.key ? Colors.black : Colors.white,
                      ),
                      onSelected: (_) {
                        setState(() => _tab = entry.key);
                        _load();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Row(
            children: _categories.entries
                .map(
                  (entry) => Padding(
                    padding: const EdgeInsetsDirectional.only(end: 7),
                    child: FilterChip(
                      label: Text(entry.value),
                      selected: _category == entry.key,
                      onSelected: (_) {
                        setState(() => _category = entry.key);
                        _load();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        Expanded(
          child: _loading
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
                          Icons.cloud_off,
                          color: Colors.orangeAccent,
                          size: 40,
                        ),
                        const SizedBox(height: 10),
                        Text(_error!, textAlign: TextAlign.center),
                        TextButton(
                          onPressed: _load,
                          child: Text(AppLocalizations.of(context)!.retry),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: _moments.isEmpty
                      ? ListView(
                          children: [
                            SizedBox(height: 150),
                            Center(
                              child: Text(
                                AppLocalizations.of(context)!.emptyMoments,
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 90),
                          itemCount: _moments.length + (_hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index == _moments.length) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 18,
                                ),
                                child: Center(
                                  child: _loadingMore
                                      ? const CircularProgressIndicator(
                                          color: HamsatApp.gold,
                                        )
                                      : OutlinedButton.icon(
                                          onPressed: () => _load(append: true),
                                          icon: const Icon(Icons.expand_more),
                                          label: Text(
                                            AppLocalizations.of(
                                              context,
                                            )!.loadMore,
                                          ),
                                        ),
                                ),
                              );
                            }
                            final moment = _moments[index];
                            final profile =
                                moment['profile'] as Map<String, dynamic>;
                            final avatar = profile['avatar_url']?.toString();
                            final comments = (moment['comments'] as List)
                                .cast<Map<String, dynamic>>();
                            final created = DateTime.tryParse(
                              moment['created_at']?.toString() ?? '',
                            );
                            return Card(
                              color: HamsatApp.surface,
                              margin: const EdgeInsets.only(bottom: 12),
                              clipBehavior: Clip.antiAlias,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 21,
                                          backgroundColor: HamsatApp.teal,
                                          backgroundImage:
                                              avatar != null &&
                                                  avatar.isNotEmpty
                                              ? NetworkImage(avatar)
                                              : null,
                                          child:
                                              avatar == null || avatar.isEmpty
                                              ? const Icon(Icons.person)
                                              : null,
                                        ),
                                        const SizedBox(width: 9),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                profile['display_name']
                                                        ?.toString() ??
                                                    AppLocalizations.of(
                                                      context,
                                                    )!.defaultMember,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              Text(
                                                '@' +
                                                    (profile['handle']
                                                            ?.toString() ??
                                                        '') +
                                                    ' · ' +
                                                    (created == null
                                                        ? ''
                                                        : MaterialLocalizations.of(
                                                            context,
                                                          ).formatShortDate(
                                                            created.toLocal(),
                                                          )),
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.white54,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: () => _options(moment),
                                          icon: const Icon(Icons.more_horiz),
                                        ),
                                      ],
                                    ),
                                    if ((moment['body'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      Text(
                                        moment['body'].toString(),
                                        style: const TextStyle(height: 1.45),
                                      ),
                                    ],
                                    if ((moment['image_url'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(13),
                                        child: Image.network(
                                          moment['image_url'].toString(),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const SizedBox(
                                                height: 140,
                                                child: Center(
                                                  child: Icon(
                                                    Icons.broken_image_outlined,
                                                  ),
                                                ),
                                              ),
                                        ),
                                      ),
                                    ],
                                    if ((moment['video_url'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      _MomentVideo(
                                        url: moment['video_url'].toString(),
                                      ),
                                    ],
                                    if ((moment['location'] ?? '')
                                        .toString()
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_outlined,
                                            color: HamsatApp.teal,
                                            size: 16,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            moment['location'].toString(),
                                            style: const TextStyle(
                                              color: Colors.white60,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    const SizedBox(height: 10),
                                    Row(
                                      children: [
                                        Text(
                                          _categories[moment['category']
                                                  ?.toString()] ??
                                              AppLocalizations.of(
                                                context,
                                              )!.categoryAll,
                                          style: const TextStyle(
                                            color: HamsatApp.teal,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const Spacer(),
                                        Text(
                                          AppLocalizations.of(
                                                context,
                                              )!.viewsLabel +
                                              ' ' +
                                              (moment['view_count'] ?? 0)
                                                  .toString(),
                                          style: const TextStyle(
                                            color: Colors.white38,
                                            fontSize: 11,
                                          ),
                                        ),
                                        if (moment['is_edited'] == true)
                                          Text(
                                            AppLocalizations.of(
                                              context,
                                            )!.editedLabel,
                                            style: TextStyle(
                                              color: Colors.white38,
                                              fontSize: 11,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const Divider(height: 18),
                                    Row(
                                      children: [
                                        TextButton.icon(
                                          onPressed: () => _toggleLike(moment),
                                          icon: Icon(
                                            moment['liked_by_me'] == true
                                                ? Icons.favorite
                                                : Icons.favorite_border,
                                            color: moment['liked_by_me'] == true
                                                ? Colors.redAccent
                                                : HamsatApp.gold,
                                          ),
                                          label: Text(
                                            (moment['likes_count'] ?? 0)
                                                .toString(),
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed:
                                              moment['can_comment'] == true
                                              ? () => _comment(moment)
                                              : null,
                                          icon: const Icon(
                                            Icons.mode_comment_outlined,
                                          ),
                                          label: Text(
                                            comments.length.toString(),
                                          ),
                                        ),
                                        const Spacer(),
                                        IconButton(
                                          tooltip:
                                              moment['bookmarked_by_me'] == true
                                              ? AppLocalizations.of(
                                                  context,
                                                )!.removeSavedMoment
                                              : AppLocalizations.of(
                                                  context,
                                                )!.saveMoment,
                                          onPressed: () => _bookmark(moment),
                                          icon: Icon(
                                            moment['bookmarked_by_me'] == true
                                                ? Icons.bookmark
                                                : Icons.bookmark_border,
                                            color: HamsatApp.gold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (comments.isNotEmpty) ...[
                                      const Divider(height: 8),
                                      for (final comment in comments.take(3))
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 3,
                                                    ),
                                                child: Text(
                                                  ((comment['profile']
                                                                  as Map<
                                                                    String,
                                                                    dynamic
                                                                  >)['display_name'] ??
                                                              AppLocalizations.of(
                                                                context,
                                                              )!.defaultMember)
                                                          .toString() +
                                                      ': ' +
                                                      (comment['body'] ?? '')
                                                          .toString(),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.white70,
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (comment['user_id'] !=
                                                _client.auth.currentUser?.id)
                                              PopupMenuButton<String>(
                                                onSelected: (value) async {
                                                  if (value == 'report') {
                                                    try {
                                                      await _client
                                                          .from(
                                                            'moment_comment_reports',
                                                          )
                                                          .insert({
                                                            'comment_id':
                                                                comment['id'],
                                                            'reporter_id':
                                                                _client
                                                                    .auth
                                                                    .currentUser
                                                                    ?.id,
                                                            'reported_user_id':
                                                                comment['user_id'],
                                                            'reason': 'other',
                                                            'details':
                                                                AppLocalizations.of(
                                                                  context,
                                                                )!.reportFlutterDetails,
                                                          });
                                                      if (mounted)
                                                        ScaffoldMessenger.of(
                                                          context,
                                                        ).showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                              AppLocalizations.of(
                                                                context,
                                                              )!.commentReportSent,
                                                            ),
                                                          ),
                                                        );
                                                    } catch (error) {
                                                      if (mounted)
                                                        ScaffoldMessenger.of(
                                                          context,
                                                        ).showSnackBar(
                                                          SnackBar(
                                                            content: Text(
                                                              error.toString(),
                                                            ),
                                                          ),
                                                        );
                                                    }
                                                  }
                                                },
                                                itemBuilder: (_) => [
                                                  PopupMenuItem(
                                                    value: 'report',
                                                    child: Text(
                                                      AppLocalizations.of(
                                                        context,
                                                      )!.reportComment,
                                                    ),
                                                  ),
                                                ],
                                                icon: const Icon(
                                                  Icons.more_horiz,
                                                  size: 16,
                                                  color: Colors.white54,
                                                ),
                                              ),
                                          ],
                                        ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
        ),
      ],
    ),
  );
}

class _MomentVideo extends StatefulWidget {
  const _MomentVideo({required this.url});
  final String url;
  @override
  State<_MomentVideo> createState() => _MomentVideoState();
}

class _MomentVideoState extends State<_MomentVideo> {
  VideoPlayerController? _controller;
  bool _failed = false;
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (_) {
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
    if (_failed)
      return const SizedBox(
        height: 150,
        child: Center(child: Icon(Icons.videocam_off_outlined)),
      );
    final controller = _controller;
    if (controller == null)
      return const SizedBox(
        height: 180,
        child: Center(child: CircularProgressIndicator(color: HamsatApp.gold)),
      );
    return ClipRRect(
      borderRadius: BorderRadius.circular(13),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio == 0
            ? 16 / 9
            : controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(controller),
            IconButton.filled(
              onPressed: () => setState(() {
                controller.value.isPlaying
                    ? controller.pause()
                    : controller.play();
              }),
              icon: Icon(
                controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
              ),
            ),
            PositionedDirectional(
              bottom: 0,
              start: 0,
              end: 0,
              child: VideoProgressIndicator(
                controller,
                allowScrubbing: true,
                padding: const EdgeInsets.all(8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
