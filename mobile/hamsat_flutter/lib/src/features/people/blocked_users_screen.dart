import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});
  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  final _client = HamsatSupabase.client;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _users = [];
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null)
        throw AuthException(AppLocalizations.of(context)!.loginRequired);
      final blocks = await _client
          .from('user_blocks')
          .select('blocked_id')
          .eq('blocker_id', userId);
      final ids = blocks
          .map((row) => row['blocked_id'].toString())
          .toSet()
          .toList();
      final profiles = ids.isEmpty
          ? <Map<String, dynamic>>[]
          : (await _client
                    .from('profiles')
                    .select('id,public_id,display_name,avatar_url')
                    .inFilter('id', ids))
                .cast<Map<String, dynamic>>();
      if (!mounted) return;
      setState(() {
        _users = profiles;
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

  Future<void> _unblock(Map<String, dynamic> profile) async {
    final id = profile['id']?.toString() ?? '';
    final publicId = profile['public_id'];
    if (id.isEmpty || publicId == null || _busy.contains(id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.unblockConfirmTitle),
        content: Text(
          AppLocalizations.of(context)!.unblockConfirmPrompt(
            (profile['display_name'] ??
                    AppLocalizations.of(context)!.defaultMember)
                .toString(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context)!.keepBlocked),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context)!.unblockAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy.add(id));
    try {
      await _client.rpc(
        'unblock_user',
        params: {'p_target_public_id': publicId},
      );
      await _load();
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.unblockedSuccess),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _busy.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context)!.blockedTitle)),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_error!, textAlign: TextAlign.center),
                  TextButton(
                    onPressed: _load,
                    child: Text(AppLocalizations.of(context)!.blockedRetry),
                  ),
                ],
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: _load,
            child: _users.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 160),
                      Center(
                        child: Text(AppLocalizations.of(context)!.blockedEmpty),
                      ),
                    ],
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: _users.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final profile = _users[index];
                      final avatar = profile['avatar_url']?.toString() ?? '';
                      final id = profile['id']?.toString() ?? '';
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: avatar.isEmpty
                              ? null
                              : NetworkImage(avatar),
                          child: avatar.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(
                          profile['display_name']?.toString() ??
                              AppLocalizations.of(context)!.defaultMember,
                        ),
                        subtitle: Text(
                          'HAMSAT-${(profile['public_id'] ?? '').toString().padLeft(6, '0')}',
                          textDirection: TextDirection.ltr,
                        ),
                        trailing: OutlinedButton(
                          onPressed: _busy.contains(id)
                              ? null
                              : () => _unblock(profile),
                          child: _busy.contains(id)
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('إلغاء الحظر'),
                        ),
                      );
                    },
                  ),
          ),
  );
}
