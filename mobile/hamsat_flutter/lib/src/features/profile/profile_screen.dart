import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app.dart';
import '../gifts/gifts_screen.dart';
import '../messages/inbox_screen.dart';
import '../moments/moments_screen.dart';
import '../notifications/notifications_screen.dart';
import '../people/people_screen.dart';
import '../agencies/agencies_screen.dart';
import '../safety/safety_feedback_screen.dart';
import '../wallet/store_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.profile,
    required this.balance,
    required this.onEdit,
    required this.onSignOut,
  });

  final Map<String, dynamic> profile;
  final num balance;
  final VoidCallback onEdit;
  final VoidCallback onSignOut;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final rawName = profile['display_name']?.toString().trim() ?? '';
    final name = rawName.isEmpty ? 'عضو همسات' : rawName;
    final handle = profile['safe_handle']?.toString() ?? 'member';
    final avatar = profile['avatar_url']?.toString();
    final cover = profile['cover_url']?.toString();
    final publicId = profile['public_id'];
    final vip = (profile['vip_level'] as num?)?.toInt() ?? 0;
    final wealth = (profile['wealth_level'] as num?)?.toInt() ?? 1;
    final charisma = (profile['charisma_level'] as num?)?.toInt() ?? 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('خاصتي'),
        actions: [
          IconButton(
            tooltip: 'تعديل الملف الشخصي',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 26),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            decoration: BoxDecoration(
              color: HamsatApp.surface,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: HamsatApp.gold.withValues(alpha: .25)),
              image: cover != null && cover.isNotEmpty
                  ? DecorationImage(
                      image: NetworkImage(cover),
                      fit: BoxFit.cover,
                      colorFilter: const ColorFilter.mode(Color(0x99000000), BlendMode.darken),
                    )
                  : null,
            ),
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: HamsatApp.teal,
                  backgroundImage: avatar != null && avatar.isNotEmpty ? NetworkImage(avatar) : null,
                  child: avatar == null || avatar.isEmpty
                      ? Text(name.characters.first, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold))
                      : null,
                ),
                const SizedBox(height: 12),
                Text(name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text('@$handle', textDirection: TextDirection.ltr,
                    style: const TextStyle(color: HamsatApp.teal, fontSize: 13)),
                if (publicId != null) ...[
                  const SizedBox(height: 5),
                  InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: publicId.toString()));
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ HAMSAT ID')));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: BorderRadius.circular(18)),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.copy, size: 13, color: HamsatApp.gold),
                        const SizedBox(width: 6),
                        Text('HAMSAT-${publicId.toString().padLeft(6, '0')}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ]),
                    ),
                  ),
                ],
                if ((profile['bio'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(profile['bio'].toString(), textAlign: TextAlign.center),
                ],
                if ((profile['country'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(profile['country'].toString(), style: const TextStyle(color: Colors.white60, fontSize: 12)),
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 9,
                  runSpacing: 9,
                  children: [
                    _LevelChip(label: 'VIP', value: vip),
                    _LevelChip(label: 'الثروة', value: wealth),
                    _LevelChip(label: 'الكاريزما', value: charisma),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _BalanceTile(balance: balance, onTap: () => _open(context, const WalletScreen())),
          const SizedBox(height: 20),
          const Text('مستويات همسات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _LevelCard(label: 'الكاريزما', value: charisma, icon: Icons.auto_awesome)),
            const SizedBox(width: 8),
            Expanded(child: _LevelCard(label: 'الثروة', value: wealth, icon: Icons.diamond_outlined)),
            const SizedBox(width: 8),
            Expanded(child: _LevelCard(label: 'VIP', value: vip, icon: Icons.workspace_premium_outlined)),
          ]),
          const SizedBox(height: 20),
          const Text('الخدمات والأدوات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.02,
            children: [
              _ProfileAction(icon: Icons.business_outlined, label: 'الوكالة', onTap: () => _open(context, const AgenciesScreen())),
              _ProfileAction(icon: Icons.person_add_alt_1, label: 'دعوة مستخدم', onTap: () => _open(context, const PeopleScreen())),
              _ProfileAction(icon: Icons.storefront_outlined, label: 'المتجر', onTap: () => _open(context, const StoreScreen(initialTab: 0))),
              _ProfileAction(icon: Icons.backpack_outlined, label: 'الحقيبة', onTap: () => _open(context, const StoreScreen(initialTab: 1))),
              _ProfileAction(icon: Icons.card_giftcard, label: 'الهدايا', onTap: () => _open(context, const GiftsScreen())),
              _ProfileAction(icon: Icons.auto_awesome_outlined, label: 'لحظاتي', onTap: () => _open(context, const MomentsScreen())),
              _ProfileAction(icon: Icons.chat_bubble_outline, label: 'الرسائل', onTap: () => _open(context, const InboxScreen())),
              _ProfileAction(icon: Icons.notifications_none, label: 'الإشعارات', onTap: () => _open(context, const NotificationsScreen())),
              _ProfileAction(icon: Icons.shield_outlined, label: 'الأمان والدعم', onTap: () => _open(context, const SafetyFeedbackScreen())),
            ],
          ),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('تسجيل الخروج'),
            style: OutlinedButton.styleFrom(foregroundColor: Colors.white70, side: const BorderSide(color: Colors.white24)),
          ),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.label, required this.value, required this.icon});
  final String label;
  final int value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 7),
    decoration: BoxDecoration(
      color: HamsatApp.surface,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: HamsatApp.gold.withValues(alpha: .18)),
    ),
    child: Column(children: [
      Icon(icon, color: HamsatApp.gold, size: 25),
      const SizedBox(height: 7),
      Text('$value', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: HamsatApp.gold)),
      Text(label, style: const TextStyle(fontSize: 11, color: Colors.white70)),
    ]),
  );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0x332D8C82),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: HamsatApp.teal.withValues(alpha: .4)),
    ),
    child: Text('$label $value', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
  );
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({required this.balance, required this.onTap});
  final num balance;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: HamsatApp.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        child: Row(
          children: [
            const Icon(Icons.account_balance_wallet_outlined, color: HamsatApp.gold, size: 27),
            const SizedBox(width: 12),
            const Expanded(child: Text('محفظتي')),
            Text(balance.toString(), style: const TextStyle(color: HamsatApp.gold, fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_left, color: Colors.white54, size: 26),
          ],
        ),
      ),
    ),
  );
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: HamsatApp.surface,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: HamsatApp.gold, size: 28),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    ),
  );
}
