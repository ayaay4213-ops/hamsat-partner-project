import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

const _hamsatInviteBase = 'https://hamsat-preview-git-hamsat-official-hamsat.vercel.app/';

class HamsatInviteScreen extends StatefulWidget {
  const HamsatInviteScreen({super.key});

  @override
  State<HamsatInviteScreen> createState() => _HamsatInviteScreenState();
}

class _HamsatInviteScreenState extends State<HamsatInviteScreen> {
  String? _inviteUrl;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadInvite();
  }

  Future<void> _loadInvite() async {
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      final profile = await HamsatSupabase.client.from('profiles')
          .select('handle').eq('id', user.id).maybeSingle();
      final handle = (profile?['handle'] ?? '').toString().trim();
      if (handle.isEmpty) throw Exception('أضيفي اسم مستخدم لحسابك أولاً.');
      if (!mounted) return;
      setState(() => _inviteUrl = '$_hamsatInviteBase#/u/${Uri.encodeComponent(handle)}');
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    }
  }

  Future<void> _copyInvite() async {
    final url = _inviteUrl;
    if (url == null) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('تم نسخ رابط ملفك لمشاركته.')),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('دعوة الأصدقاء'),
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: HamsatColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.person_add_alt_1_rounded, color: HamsatColors.gold, size: 48),
            const SizedBox(height: 16),
            const Text('ادعي أصدقاءك إلى همسات',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            const Text('شاركي رابط ملفك الشخصي حتى يتمكن أصدقاؤك من العثور عليك والانضمام إلى مجتمع HAMSAT.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.6)),
            const SizedBox(height: 22),
            if (_inviteUrl != null)
              FilledButton.icon(
                onPressed: _copyInvite,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('نسخ رابط الدعوة'),
                style: FilledButton.styleFrom(
                  backgroundColor: HamsatColors.gold,
                  foregroundColor: const Color(0xFF211709),
                  minimumSize: const Size.fromHeight(48),
                ),
              )
            else if (_error != null)
              Text(_error!, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.orangeAccent))
            else
              const CircularProgressIndicator(color: HamsatColors.gold),
            const SizedBox(height: 16),
            const Text('نظام مكافآت الإحالة غير مفعّل حالياً.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 11)),
          ]),
        ),
      ),
    ),
  );
}

class HamsatAristocracyScreen extends StatelessWidget {
  const HamsatAristocracyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('الأرستقراطية VIP'),
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
    ),
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: HamsatColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: HamsatColors.gold.withValues(alpha: .28)),
          ),
          child: const Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.workspace_premium_rounded, color: HamsatColors.gold, size: 50),
            SizedBox(height: 16),
            Text('عضويات كبار الشخصيات ومزاياها الحصرية',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFFF4E7CC), fontSize: 19, fontWeight: FontWeight.w800)),
            SizedBox(height: 12),
            Text('نعمل على تجهيز هذه الصفحة لتكون جزءاً من تجربة HAMSAT. لا توجد حالياً عملية شراء أو مزايا إضافية مفعّلة من هذه الشاشة.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.7)),
          ]),
        ),
      ),
    ),
  );
}
