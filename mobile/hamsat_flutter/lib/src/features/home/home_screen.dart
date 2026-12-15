import 'package:flutter/material.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import '../rooms/room_screen.dart';
import '../wallet/store_screen.dart';
import '../notifications/notifications_screen.dart';
import '../gifts/gifts_screen.dart';
import '../messages/inbox_screen.dart';
import '../moments/moments_screen.dart';
import '../agencies/agencies_screen.dart';
import '../safety/safety_feedback_screen.dart';
import '../people/people_screen.dart';
import '../admin/admin_screen.dart';
import 'home_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repository = HomeRepository();
  late Future<HamsatHomeData> _load;

  @override
  void initState() {
    super.initState();
    _load = _repository.load();
  }

  Future<void> _refresh() async {
    final next = _repository.load();
    setState(() => _load = next);
    await next;
  }

  Future<void> _editProfile(Map<String, dynamic>? profile) async {
    final handle = TextEditingController(text: profile?['safe_handle'] == 'عضو' ? '' : profile?['safe_handle']?.toString());
    final name = TextEditingController(text: profile?['display_name']?.toString() ?? '');
    final bio = TextEditingController(text: profile?['bio']?.toString() ?? '');
    final country = TextEditingController(text: profile?['country']?.toString() ?? '');
    final formKey = GlobalKey<FormState>();
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: HamsatApp.surface,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('إعداد الملف الشخصي', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextFormField(controller: name, decoration: const InputDecoration(labelText: 'الاسم الظاهر'), validator: (v) => (v ?? '').trim().isEmpty ? 'اكتبي اسمك الظاهر' : null),
                const SizedBox(height: 10),
                TextFormField(controller: handle, textDirection: TextDirection.ltr, decoration: const InputDecoration(labelText: 'اسم المستخدم', hintText: 'username'), validator: (v) => (v ?? '').trim().isEmpty || (v ?? '').contains('@') ? 'اختاري اسم مستخدم بدون بريد إلكتروني' : null),
                const SizedBox(height: 10),
                TextFormField(controller: bio, maxLines: 2, decoration: const InputDecoration(labelText: 'نبذة عنك')),
                const SizedBox(height: 10),
                TextFormField(controller: country, decoration: const InputDecoration(labelText: 'البلد')),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    try {
                      await _repository.saveMyProfile(handle: handle.text, displayName: name.text, bio: bio.text, country: country.text);
                      if (context.mounted) Navigator.pop(context, true);
                    } catch (error) {
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
                    }
                  },
                  child: const Text('حفظ الملف الشخصي'),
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
  }


  Future<void> _createRoom() async {
    final controller = TextEditingController();
    final title = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('إنشاء غرفة صوتية'),
      content: TextField(controller: controller, maxLength: 50, decoration: const InputDecoration(labelText: 'اسم الغرفة')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('إنشاء')),
      ],
    ));
    controller.dispose();
    if ((title ?? '').isEmpty) return;
    try {
      final roomId = await HamsatSupabase.client.rpc('create_owned_room', params: {
        'p_title': title,
        'p_topic': 'عام',
        'p_description': '',
        'p_cover_url': null,
      });
      await _refresh();
      if (!mounted) return;
      if (roomId != null) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(roomId: roomId.toString(), roomTitle: title!)));
      }
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  Future<void> _signOut() async {
    await HamsatSupabase.client.auth.signOut();
  }

  void _openMainTab(int index) {
    if (index == 0) return;
    if (index == 1) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MomentsScreen()));
      return;
    }
    if (index == 2) {
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const InboxScreen()));
      return;
    }
    _repository.load().then((data) {
      if (mounted) _editProfile(data.profile);
    }).catchError((error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('HAMSAT', textDirection: TextDirection.ltr),
          actions: [
            IconButton(tooltip: 'تحديث', onPressed: _refresh, icon: const Icon(Icons.refresh)),
            IconButton(tooltip: 'تسجيل الخروج', onPressed: _signOut, icon: const Icon(Icons.logout)),
          ],
        ),
        body: FutureBuilder<HamsatHomeData>(
          future: _load,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: HamsatApp.gold));
            }
            if (snapshot.hasError) {
              return _ErrorState(message: snapshot.error.toString(), onRetry: _refresh);
            }
            final data = snapshot.data!;
            final profile = data.profile;
            if (profile == null || (profile['display_name'] ?? '').toString().trim().isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_add_alt_1, size: 54, color: HamsatApp.gold),
                      const SizedBox(height: 14),
                      const Text('أكملي ملفك الشخصي', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      const Text('اختاري اسمًا ظاهرًا واسم مستخدم قبل متابعة استخدام همسات.', textAlign: TextAlign.center),
                      const SizedBox(height: 18),
                      FilledButton(onPressed: () => _editProfile(profile), child: const Text('إعداد الملف الشخصي')),
                    ],
                  ),
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  _ProfileCard(profile: profile, balance: data.walletBalance, onEdit: () => _editProfile(profile)),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: _QuickLink(icon: Icons.account_balance_wallet_outlined, label: 'المحفظة', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen())))),
                    const SizedBox(width: 10),
                    Expanded(child: _QuickLink(icon: Icons.storefront_outlined, label: 'المتجر', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen())))),
                    const SizedBox(width: 10),
                    Expanded(child: _QuickLink(icon: Icons.notifications_none, label: 'الإشعارات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())))),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(child: _QuickLink(icon: Icons.card_giftcard, label: 'الهدايا', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GiftsScreen())))),
                    const SizedBox(width: 10),
                    Expanded(child: _QuickLink(icon: Icons.message_outlined, label: 'الرسائل', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InboxScreen())))),
                  ]),
                  if (data.isAdmin) ...[
                    const SizedBox(height: 10),
                    _QuickLink(icon: Icons.admin_panel_settings_outlined, label: 'Super Admin', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AdminScreen()))),
                  ],
                  const SizedBox(height: 10),
                  _QuickLink(icon: Icons.people_outline, label: 'الأعضاء والمتابعة', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PeopleScreen()))),
                  const SizedBox(height: 10),
                  _QuickLink(icon: Icons.business_outlined, label: 'الوكالات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AgenciesScreen()))),
                  const SizedBox(height: 10),
                  _QuickLink(icon: Icons.shield_outlined, label: 'المساعدة والأمان', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SafetyFeedbackScreen()))),
                  const SizedBox(height: 10),
                  _QuickLink(icon: Icons.photo_camera_back_outlined, label: 'لحظات', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MomentsScreen()))),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(child: Text('الغرف الصوتية', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
                      TextButton.icon(onPressed: _createRoom, icon: const Icon(Icons.add), label: const Text('إنشاء غرفة')),
                      Text('${data.rooms.length} غرفة', style: TextStyle(color: Colors.white.withValues(alpha: .6))),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data.rooms.isEmpty)
                    const _EmptyRooms()
                  else
                    ...data.rooms.map((room) => _RoomTile(room: room)),
                  const SizedBox(height: 20),
                  const Text('المزيد من أقسام همسات سيُنقل تباعًا بعد اعتماد بيانات الصفحة والغرف.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            );
          },
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: 0,
          onDestinationSelected: _openMainTab,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.meeting_room_outlined), selectedIcon: Icon(Icons.meeting_room), label: 'الغرف'),
            NavigationDestination(icon: Icon(Icons.auto_awesome_outlined), selectedIcon: Icon(Icons.auto_awesome), label: 'لحظات'),
            NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'الرسائل'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'خاصتي'),
          ],
        ),
      );
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile, required this.balance, required this.onEdit});
  final Map<String, dynamic> profile;
  final num balance;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final avatar = profile['avatar_url']?.toString();
    final name = profile['display_name']?.toString() ?? 'عضو';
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
                backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
                child: avatar == null || avatar.isEmpty ? Text(name.characters.first, style: const TextStyle(fontSize: 23)) : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  Text('@${profile['safe_handle']}', textDirection: TextDirection.ltr, style: const TextStyle(color: HamsatApp.teal)),
                  if (profile['public_id'] != null)
                    Text('HAMSAT-${profile['public_id'].toString().padLeft(6, '0')}', textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white54, fontSize: 11)),
                ]),
              ),
              IconButton(onPressed: onEdit, icon: const Icon(Icons.edit_outlined)),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, color: HamsatApp.gold),
              const SizedBox(width: 8),
              const Expanded(child: Text('رصيد محفظتك')),
              Text(balance.toString(), style: const TextStyle(color: HamsatApp.gold, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _RoomTile extends StatelessWidget {
  const _RoomTile({required this.room});
  final Map<String, dynamic> room;

  @override
  Widget build(BuildContext context) {
    final cover = room['cover_url']?.toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: HamsatApp.surface, borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: HamsatApp.teal.withValues(alpha: .2),
          backgroundImage: cover != null && cover.isNotEmpty ? NetworkImage(cover) : null,
          child: cover == null || cover.isEmpty ? Text(room['room_emoji']?.toString() ?? '🎙️') : null,
        ),
        title: Text(room['title']?.toString() ?? 'غرفة همسات', maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${room['topic'] ?? 'عام'} · ${room['owner_name']} · ${room['member_count']} متصل'),
        trailing: const Icon(Icons.chevron_left, color: HamsatApp.gold),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => RoomScreen(roomId: room['id'].toString(), roomTitle: room['title']?.toString() ?? 'غرفة همسات'),
        )),
      ),
    );
  }
}

class _EmptyRooms extends StatelessWidget {
  const _EmptyRooms();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(28),
    child: Column(children: [
      Icon(Icons.graphic_eq, size: 42, color: HamsatApp.gold),
      SizedBox(height: 8),
      Text('لا توجد غرف ظاهرة حاليًا'),
    ]),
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
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_outlined, color: Colors.orangeAccent, size: 42),
        const SizedBox(height: 12),
        const Text('تعذر تحميل بيانات همسات', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12)),
        const SizedBox(height: 16),
        FilledButton(onPressed: onRetry, child: const Text('إعادة المحاولة')),
      ]),
    ),
  );
}

class _QuickLink extends StatelessWidget {
  const _QuickLink({required this.icon, required this.label, required this.onTap});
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
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: HamsatApp.gold),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
      ),
    ),
  );
}
