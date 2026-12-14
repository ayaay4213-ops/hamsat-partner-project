import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';

class GiftsScreen extends StatefulWidget {
  const GiftsScreen({super.key});
  @override
  State<GiftsScreen> createState() => _GiftsScreenState();
}

class _GiftsScreenState extends State<GiftsScreen> {
  final _client = HamsatSupabase.client;
  final _recipientController = TextEditingController();
  List<Map<String, dynamic>> _gifts = [];
  bool _loading = true;
  String? _error;
  String? _sendingGiftId;

  @override
  void initState() { super.initState(); _load(); }
  @override
  void dispose() { _recipientController.dispose(); super.dispose(); }

  Future<void> _load() async {
    try {
      final rows = await _client.from('gifts').select('*').eq('active', true).order('price');
      if (mounted) setState(() { _gifts = rows.cast<Map<String, dynamic>>(); _loading = false; _error = null; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  String _requestId() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = Uint8List.fromList(bytes).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0,8)}-${hex.substring(8,12)}-${hex.substring(12,16)}-${hex.substring(16,20)}-${hex.substring(20)}';
  }

  Future<void> _send(Map<String, dynamic> gift) async {
    final raw = _recipientController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتبي اسم المستخدم أو رقم HAMSAT للمستلم.')));
      return;
    }
    try {
      final isId = RegExp(r'^(?:HAMSAT-?)?\d+$', caseSensitive: false).hasMatch(raw);
      final idText = raw.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '');
      final query = _client.from('profiles').select('id,handle,display_name,public_id');
      final recipient = isId
        ? await query.eq('public_id', int.parse(idText)).maybeSingle()
        : await query.eq('handle', raw.toLowerCase()).maybeSingle();
      if (recipient == null) throw const AuthException('لم نعثر على هذا العضو.');
      final confirm = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
        title: const Text('تأكيد إرسال الهدية'),
        content: Text('إرسال ${gift['name']} إلى ${recipient['display_name'] ?? recipient['handle']} مقابل ${gift['price']} Coins؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('إرسال الهدية')),
        ],
      ));
      if (confirm != true) return;
      setState(() => _sendingGiftId = gift['id'].toString());
      await _client.rpc('send_gift', params: {
        'p_recipient': recipient['id'],
        'p_gift_id': gift['id'],
        'p_quantity': 1,
        'p_request_id': _requestId(),
      });
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الهدية.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sendingGiftId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('الهدايا')),
    body: _loading ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
      : _error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text(_error!), TextButton(onPressed: _load, child: const Text('إعادة المحاولة'))]))
      : Column(children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _recipientController,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(labelText: 'المستلم: اسم المستخدم أو HAMSAT ID', hintText: 'username أو HAMSAT-000123'),
            ),
          ),
          Expanded(child: RefreshIndicator(onRefresh: _load, child: _gifts.isEmpty
            ? const Center(child: Text('لا توجد هدايا متاحة حاليًا.'))
            : GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .83),
              itemCount: _gifts.length,
              itemBuilder: (context, index) {
                final gift = _gifts[index];
                final busy = _sendingGiftId == gift['id'].toString();
                final image = gift['image_url']?.toString();
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: HamsatApp.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white10)),
                  child: Column(children: [
                    Expanded(child: image != null && image.startsWith('http')
                      ? Image.network(image, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.card_giftcard, size: 48, color: HamsatApp.gold))
                      : const Icon(Icons.card_giftcard, size: 48, color: HamsatApp.gold)),
                    Text(gift['name']?.toString() ?? 'هدية', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('${gift['price'] ?? 0} Coins', style: const TextStyle(color: HamsatApp.gold, fontSize: 12)),
                    const SizedBox(height: 6),
                    SizedBox(width: double.infinity, child: FilledButton(
                      onPressed: busy ? null : () => _send(gift),
                      child: busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('إرسال'),
                    )),
                  ]),
                );
              },
            )),
          ),
        ]),
  );
}
