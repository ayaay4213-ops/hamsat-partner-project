import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../app.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';
import '../../services/hamsat_supabase.dart';
import '../rooms/room_screen.dart';
import '../notifications/notifications_screen.dart';
import '../messages/inbox_screen.dart';
import '../moments/moments_screen.dart';
import '../people/people_screen.dart';
import '../admin/admin_screen.dart';
import '../profile/profile_screen.dart';
import '../../theme/hamsat_original_assets.dart';
import 'home_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repository = HomeRepository();
  late Future<HamsatHomeData> _load;
  String _roomMode = 'active';
  String _country = 'all';
  int _selectedTab = 0;
  Timer? _presenceTimer;

  @override
  void initState() {
    super.initState();
    _load = _repository.load();
    _presenceTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _refreshPresence(),
    );
  }

  Future<void> _refreshPresence() async {
    try {
      final counts = await _repository.loadPresenceCounts();
      final current = await _load;
      final rooms = current.rooms
          .map(
            (room) => {
              ...room,
              'member_count': counts[room['id'].toString()] ?? 0,
            },
          )
          .toList();
      if (!mounted) return;
      setState(
        () => _load = Future.value(
          HamsatHomeData(
            profile: current.profile,
            rooms: rooms,
            walletBalance: current.walletBalance,
            isAdmin: current.isAdmin,
          ),
        ),
      );
    } catch (_) {
      // Presence refresh is best-effort; keep the last known home state.
    }
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    super.dispose();
  }

  Future<void> _refresh() async {
    final next = _repository.load();
    setState(() => _load = next);
    await next;
  }

  Future<bool> _editProfile(Map<String, dynamic>? profile) async {
    final handle = TextEditingController(
      text: profile?['safe_handle'] == 'عضو'
          ? ''
          : profile?['safe_handle']?.toString(),
    );
    final name = TextEditingController(
      text: profile?['display_name']?.toString() ?? '',
    );
    final bio = TextEditingController(text: profile?['bio']?.toString() ?? '');
    final country = TextEditingController(
      text: profile?['country']?.toString() ?? '',
    );
    final formKey = GlobalKey<FormState>();
    final picker = ImagePicker();
    XFile? avatarFile;
    XFile? coverFile;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatApp.surface,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  AppLocalizations.of(context)!.profileSettings,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: name,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.displayName,
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? AppLocalizations.of(context)!.enterDisplayName
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: handle,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.username,
                    hintText: 'username',
                  ),
                  validator: (v) =>
                      (v ?? '').trim().isEmpty || (v ?? '').contains('@')
                      ? AppLocalizations.of(context)!.chooseUsernameNoEmail
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: bio,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.bio,
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: country,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.country,
                  ),
                ),
                const SizedBox(height: 12),
                StatefulBuilder(
                  builder: (context, refresh) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final file = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                            maxWidth: 1600,
                          );
                          if (file != null) refresh(() => avatarFile = file);
                        },
                        icon: const Icon(Icons.account_circle_outlined),
                        label: Text(
                          avatarFile == null
                              ? AppLocalizations.of(context)!.changeAvatar
                              : AppLocalizations.of(context)!.avatarSelected,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final file = await picker.pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 88,
                            maxWidth: 1920,
                          );
                          if (file != null) refresh(() => coverFile = file);
                        },
                        icon: const Icon(Icons.panorama_outlined),
                        label: Text(
                          coverFile == null
                              ? AppLocalizations.of(context)!.changeCover
                              : AppLocalizations.of(context)!.coverSelected,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    try {
                      String? avatarUrl = profile?['avatar_url']?.toString();
                      if (avatarFile != null) {
                        avatarUrl = await _repository.uploadProfileImage(
                          avatarFile!,
                          'avatars',
                        );
                      }
                      String? coverUrl = profile?['cover_url']?.toString();
                      if (coverFile != null) {
                        coverUrl = await _repository.uploadProfileImage(
                          coverFile!,
                          'profile-covers',
                        );
                      }
                      await _repository.saveMyProfile(
                        handle: handle.text,
                        displayName: name.text,
                        bio: bio.text,
                        country: country.text,
                        avatarUrl: avatarUrl,
                        coverUrl: coverUrl,
                      );
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (error) {
                      if (context.mounted)
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())),
                        );
                    }
                  },
                  child: Text(AppLocalizations.of(context)!.saveProfile),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    handle.dispose();
    name.dispose();
    bio.dispose();
    country.dispose();
    if (saved == true) await _refresh();
    return saved == true;
  }

  Future<void> _createRoom() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.createVoiceRoom),
        content: TextField(
          controller: controller,
          maxLength: 50,
          decoration: InputDecoration(
            labelText: AppLocalizations.of(context)!.roomName,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: Text(AppLocalizations.of(context)!.create),
          ),
        ],
      ),
    );
    controller.dispose();
    if ((title ?? '').isEmpty) return;
    try {
      final roomId = await HamsatSupabase.client.rpc(
        'create_owned_room',
        params: {
          'p_title': title,
          'p_topic': 'عام',
          'p_description': '',
          'p_cover_url': null,
        },
      );
      await _refresh();
      if (!mounted) return;
      if (roomId != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                RoomScreen(roomId: roomId.toString(), roomTitle: title!),
          ),
        );
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _signOut() async {
    await HamsatSupabase.client.auth.signOut();
  }

  Future<void> _openMainTab(int index) async {
    if (index == 0) {
      if (mounted) setState(() => _selectedTab = 0);
      return;
    }
    setState(() => _selectedTab = index);
    try {
      if (index == 1) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const MomentsScreen()));
      } else if (index == 2) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const InboxScreen()));
      } else if (index == 3) {
        final data = await _repository.load();
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ProfileScreen(
              profile: data.profile ?? const <String, dynamic>{},
              balance: data.walletBalance,
              onEdit: () async {
                final saved = await _editProfile(data.profile);
                if (!saved || !mounted) return;
                Navigator.of(context).pop();
                await _openMainTab(3);
              },
              onSignOut: _signOut,
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _selectedTab = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('HAMSAT', textDirection: TextDirection.ltr),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            tooltip: l10n.language,
            icon: const Icon(Icons.translate),
            onSelected: (value) => HamsatApp.setLocale(Locale(value)),
            itemBuilder: (_) => [
              PopupMenuItem(value: 'ar', child: Text(l10n.arabic)),
              PopupMenuItem(value: 'en', child: Text(l10n.english)),
            ],
          ),
          IconButton(
            tooltip: l10n.signOut,
            onPressed: _signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: FutureBuilder<HamsatHomeData>(
        future: _load,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: HamsatApp.gold),
            );
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _refresh,
            );
          }
          final data = snapshot.data!;
          final profile = data.profile;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'HAMSAT',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2,
                          color: HamsatApp.gold,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.membersTooltip,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PeopleScreen()),
                      ),
                      icon: const Icon(Icons.people_alt_outlined),
                    ),
                    IconButton(
                      tooltip: l10n.notificationsTooltip,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const NotificationsScreen(),
                        ),
                      ),
                      icon: const Icon(Icons.notifications_none),
                    ),
                  ],
                ),
                if (profile != null) ...[
                  const SizedBox(height: 8),
                  _ProfileCard(
                    profile: profile,
                    balance: data.walletBalance,
                    onEdit: () => _editProfile(profile),
                  ),
                ] else
                  const SizedBox(height: 8),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.voiceRooms,
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _createRoom,
                      icon: const Icon(Icons.add),
                      label: Text(l10n.createRoom),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final mode in ['all', 'active', 'newest'])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(
                              mode == 'all'
                                  ? l10n.all
                                  : mode == 'active'
                                  ? l10n.mostActive
                                  : l10n.newest,
                            ),
                            selected: _roomMode == mode,
                            onSelected: (_) => setState(() => _roomMode = mode),
                            selectedColor: HamsatApp.gold,
                            labelStyle: TextStyle(
                              color: _roomMode == mode
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final country in [
                        'all',
                        ...data.rooms
                            .map((r) => (r['owner_country'] ?? '').toString())
                            .where((v) => v.isNotEmpty)
                            .toSet()
                            .toList()
                          ..sort(),
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: FilterChip(
                            label: Text(
                              country == 'all' ? l10n.allCountries : country,
                            ),
                            selected: _country == country,
                            onSelected: (_) =>
                                setState(() => _country = country),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Builder(
                  builder: (context) {
                    final rooms = data.rooms
                        .where(
                          (room) =>
                              _country == 'all' ||
                              (room['owner_country'] ?? '').toString() ==
                                  _country,
                        )
                        .toList();
                    if (_roomMode == 'active') {
                      rooms.sort(
                        (a, b) => ((b['member_count'] ?? 0) as num).compareTo(
                          (a['member_count'] ?? 0) as num,
                        ),
                      );
                    } else if (_roomMode == 'newest') {
                      rooms.sort(
                        (a, b) => (b['created_at'] ?? '').toString().compareTo(
                          (a['created_at'] ?? '').toString(),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (rooms.isEmpty)
                          const _EmptyRooms()
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: rooms.length,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 1.12,
                                ),
                            itemBuilder: (context, index) =>
                                _RoomTile(room: rooms[index], rank: index + 1),
                          ),
                        if (data.isAdmin) ...[
                          const SizedBox(height: 12),
                          _QuickLink(
                            icon: Icons.admin_panel_settings_outlined,
                            label: 'Super Admin',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const AdminScreen(),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: _HamsatBottomBar(
        selectedIndex: _selectedTab,
        onSelected: _openMainTab,
        labels: [l10n.rooms, l10n.moments, l10n.messages, l10n.myProfile],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.profile,
    required this.balance,
    required this.onEdit,
  });
  final Map<String, dynamic> profile;
  final num balance;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final avatar = profile['avatar_url']?.toString();
    final rawName = profile['display_name']?.toString().trim() ?? '';
    final name = rawName.isEmpty
        ? AppLocalizations.of(context)!.defaultMember
        : rawName;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HamsatApp.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: HamsatApp.gold.withValues(alpha: .25)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 29,
                backgroundColor: HamsatApp.teal,
                backgroundImage: avatar != null && avatar.isNotEmpty
                    ? NetworkImage(avatar)
                    : null,
                child: avatar == null || avatar.isEmpty
                    ? Text(
                        name.characters.first,
                        style: const TextStyle(fontSize: 23),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      '@${profile['safe_handle']}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(color: HamsatApp.teal),
                    ),
                    if (profile['public_id'] != null)
                      Text(
                        'HAMSAT-${profile['public_id'].toString().padLeft(6, '0')}',
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: HamsatApp.gold,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(AppLocalizations.of(context)!.walletBalance),
              ),
              Text(
                balance.toString(),
                style: const TextStyle(
                  color: HamsatApp.gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room, required this.rank});
  final Map<String, dynamic> room;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final cover = room['cover_url']?.toString();
    final ownerAvatar = room['owner_avatar_url']?.toString();
    final count = (room['member_count'] as num?)?.toInt() ?? 0;
    final rawTitle = room['title']?.toString().trim() ?? '';
    final title = rawTitle.isEmpty
        ? AppLocalizations.of(context)!.defaultRoom
        : rawTitle;
    final roomId = room['public_room_id']?.toString();
    final rawOwnerName = room['owner_name']?.toString().trim() ?? '';
    final ownerName = rawOwnerName.isEmpty
        ? AppLocalizations.of(context)!.defaultMember
        : rawOwnerName;
    return Material(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(17),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                RoomScreen(roomId: room['id'].toString(), roomTitle: title),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            image: cover != null && cover.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(cover),
                    fit: BoxFit.cover,
                    colorFilter: const ColorFilter.mode(
                      Color(0x66000000),
                      BlendMode.darken,
                    ),
                  )
                : null,
            gradient: cover == null || cover.isEmpty
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF244C45), Color(0xFF17130D)],
                  )
                : null,
            border: Border.all(color: HamsatApp.gold.withValues(alpha: .20)),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover != null && cover.isNotEmpty)
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x22000000), Color(0xCC000000)],
                    ),
                  ),
                ),
              PositionedDirectional(
                top: 9,
                start: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    room['topic']?.toString().trim().isNotEmpty == true
                        ? room['topic'].toString()
                        : AppLocalizations.of(context)!.voiceRoom,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: Colors.white),
                  ),
                ),
              ),
              if (rank <= 3)
                PositionedDirectional(
                  top: 9,
                  end: 9,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: HamsatApp.gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '♛ $rank',
                      style: const TextStyle(
                        color: Colors.black,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              PositionedDirectional(
                bottom: 10,
                start: 10,
                end: 10,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: HamsatApp.teal,
                      backgroundImage:
                          ownerAvatar != null && ownerAvatar.isNotEmpty
                          ? NetworkImage(ownerAvatar)
                          : null,
                      child: ownerAvatar == null || ownerAvatar.isEmpty
                          ? Text(
                              ownerName.characters.first,
                              style: const TextStyle(fontSize: 13),
                            )
                          : null,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: Colors.white,
                            ),
                          ),
                          if (roomId != null)
                            Text(
                              roomId,
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 9,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_alt_outlined,
                          size: 15,
                          color: HamsatApp.teal,
                        ),
                        Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyRooms extends StatelessWidget {
  const _EmptyRooms();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(28),
    child: Column(
      children: [
        const Icon(Icons.graphic_eq, size: 42, color: HamsatApp.gold),
        const SizedBox(height: 8),
        Text(AppLocalizations.of(context)!.noRoomsVisible),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            color: Colors.orangeAccent,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context)!.homeLoadError,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white60, fontSize: 12),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context)!.retry),
          ),
        ],
      ),
    ),
  );
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: HamsatApp.surface,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: HamsatApp.gold),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    ),
  );
}

class _HamsatBottomBar extends StatelessWidget {
  const _HamsatBottomBar({
    required this.selectedIndex,
    required this.onSelected,
    required this.labels,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<String> labels;

  static const _iconPaths = <String>[
    'assets/me-page/الغرفPicsart_26-12-10_23-51-56-985.png',
    'assets/me-page/لحظات Picsart_26-12-10_23-57-39-226.png',
    'assets/me-page/الرسائل Picsart_26-12-10_23-53-27-218.png',
    'assets/me-page/خاصتي Picsart_26-12-10_23-55-02-448.png',
  ];

  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.of(context).size.width <= 380;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(34),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xF7251D13),
                    border: Border.all(
                      color: const Color(0xFF8E713B),
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(34),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x70000000),
                        blurRadius: 28,
                        offset: Offset(0, 8),
                      ),
                      BoxShadow(
                        color: Color(0x1FF3B73F),
                        blurRadius: 1,
                        spreadRadius: -1,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 4,
                    ),
                    child: Row(
                      children: List.generate(labels.length, (index) {
                        final selected = selectedIndex == index;
                        return Expanded(
                          child: Semantics(
                            button: true,
                            selected: selected,
                            label: labels[index],
                            child: InkWell(
                              borderRadius: BorderRadius.circular(25),
                              onTap: () => onSelected(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOut,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(25),
                                  color: selected
                                      ? const Color(0x18F3B73F)
                                      : Colors.transparent,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 3,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 31,
                                      height: 31,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        boxShadow: selected
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x66F3B73F),
                                                  blurRadius: 12,
                                                ),
                                              ]
                                            : const [],
                                      ),
                                      child: Center(
                                        child: AnimatedScale(
                                          scale: selected ? 1.08 : 1,
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          child: HamsatOriginalAssetImage(
                                            path: _iconPaths[index],
                                            width: selected ? 28 : 24,
                                            height: selected ? 28 : 24,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      labels[index],
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: narrow ? 9 : 10,
                                        fontWeight: selected
                                            ? FontWeight.w900
                                            : FontWeight.w700,
                                        color: selected
                                            ? const Color(0xFFF3B73F)
                                            : const Color(0xFFA8987E),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
