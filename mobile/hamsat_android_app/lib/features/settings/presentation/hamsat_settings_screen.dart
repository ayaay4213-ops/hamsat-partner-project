import 'package:flutter/material.dart';

import '../../../core/network/supabase_service.dart';
import '../../../core/theme/hamsat_theme.dart';

class HamsatSettingsScreen extends StatefulWidget {
  const HamsatSettingsScreen({super.key});

  @override
  State<HamsatSettingsScreen> createState() => _HamsatSettingsScreenState();
}

class _HamsatSettingsScreenState extends State<HamsatSettingsScreen> {
  bool _loading = true;
  bool _saving = false;
  bool _showOnline = true;
  bool _readReceipts = true;
  String _whoCanMessage = 'everyone';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول أولاً.');
      final row = await HamsatSupabase.client
          .from('dm_privacy_settings')
          .select('who_can_message,show_online,read_receipts')
          .eq('user_id', user.id)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _whoCanMessage = (row?['who_can_message'] ?? 'everyone').toString();
        _showOnline = row?['show_online'] != false;
        _readReceipts = row?['read_receipts'] != false;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _notice('تعذر تحميل إعدادات الخصوصية: $error');
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final user = HamsatSupabase.client.auth.currentUser;
      if (user == null) throw Exception('انتهت جلسة الدخول.');
      await HamsatSupabase.client.from('dm_privacy_settings').upsert({
        'user_id': user.id,
        'who_can_message': _whoCanMessage,
        'show_online': _showOnline,
        'read_receipts': _readReceipts,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'user_id');
      if (mounted) _notice('تم حفظ إعدادات الخصوصية.');
    } catch (error) {
      if (mounted) _notice('تعذر حفظ الإعدادات: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: HamsatColors.background,
    appBar: AppBar(
      title: const Text('الإعدادات'),
      backgroundColor: HamsatColors.scaffoldTop,
      foregroundColor: HamsatColors.gold,
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatColors.gold))
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text('الخصوصية والرسائل',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              _panel(
                child: Column(children: [
                  ListTile(
                    title: const Text('من يمكنه مراسلتي؟', textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.white)),
                    subtitle: const Text('يتحكم بمن يستطيع بدء محادثة خاصة معك.',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.white54, fontSize: 11)),
                    trailing: DropdownButton<String>(
                      value: _whoCanMessage,
                      dropdownColor: const Color(0xFF211A12),
                      style: const TextStyle(color: HamsatColors.gold),
                      underline: const SizedBox.shrink(),
                      items: const [
                        DropdownMenuItem(value: 'everyone', child: Text('الجميع')),
                        DropdownMenuItem(value: 'friends', child: Text('الأصدقاء')),
                        DropdownMenuItem(value: 'nobody', child: Text('لا أحد')),
                      ],
                      onChanged: (value) {
                        if (value != null) setState(() => _whoCanMessage = value);
                      },
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  SwitchListTile(
                    value: _showOnline,
                    activeThumbColor: HamsatColors.gold,
                    title: const Text('إظهار حالة الاتصال', textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.white)),
                    onChanged: (value) => setState(() => _showOnline = value),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  SwitchListTile(
                    value: _readReceipts,
                    activeThumbColor: HamsatColors.gold,
                    title: const Text('إيصالات قراءة الرسائل', textDirection: TextDirection.rtl,
                      style: TextStyle(color: Colors.white)),
                    onChanged: (value) => setState(() => _readReceipts = value),
                  ),
                ]),
              ),
              const SizedBox(height: 18),
              const Text('الحساب',
                textDirection: TextDirection.rtl,
                style: TextStyle(color: HamsatColors.gold, fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              _panel(child: const ListTile(
                leading: Icon(Icons.shield_outlined, color: HamsatColors.gold),
                title: Text('حماية الحساب', textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white)),
                subtitle: Text('إدارة كلمة المرور وتسجيل الدخول متاحة من شاشة الحساب.',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white54, fontSize: 11)),
              )),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _saving ? null : _save,
                icon: _saving
                    ? const SizedBox(width: 17, height: 17,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Icon(Icons.save_outlined),
                label: Text(_saving ? 'جارٍ الحفظ...' : 'حفظ الإعدادات'),
                style: FilledButton.styleFrom(
                  backgroundColor: HamsatColors.gold,
                  foregroundColor: const Color(0xFF21170A),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ],
          ),
  );

  Widget _panel({required Widget child}) => Container(
    decoration: BoxDecoration(
      color: HamsatColors.surface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: HamsatColors.gold.withValues(alpha: .18)),
    ),
    child: child,
  );
}
