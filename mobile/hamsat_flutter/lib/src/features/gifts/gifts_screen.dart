import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';

import '../../app.dart';
import '../../services/hamsat_supabase.dart';
import 'package:hamsat_flutter/l10n/app_localizations.dart';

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
  String _selectedCategory = 'app';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _recipientController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await _client
          .from('gifts')
          .select('*')
          .eq('active', true)
          .order('price');
      if (mounted)
        setState(() {
          _gifts = rows.cast<Map<String, dynamic>>();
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

  List<Map<String, dynamic>> get _visibleGifts => _gifts
      .where(
        (gift) => (gift['category']?.toString() ?? 'app') == _selectedCategory,
      )
      .toList();

  String _categoryTitle(String category) {
    final l = AppLocalizations.of(context)!;
    return switch (category) {
      'app' => l.giftCategoryFixed,
      'lucky' => l.giftCategoryLucky,
      'event' => l.giftCategoryCustom,
      'special' => l.giftCategoryLuxury,
      _ => l.giftCategoryGeneric,
    };
  }

  String _requestId() {
    final bytes = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = Uint8List.fromList(
      bytes,
    ).map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _send(Map<String, dynamic> gift) async {
    final l = AppLocalizations.of(context)!;
    final raw = _recipientController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.giftRecipientHint)));
      return;
    }
    try {
      final isId = RegExp(
        r'^(?:HAMSAT-?)?\d+$',
        caseSensitive: false,
      ).hasMatch(raw);
      final idText = raw.toUpperCase().replaceFirst(RegExp(r'^HAMSAT-?'), '');
      final query = _client
          .from('profiles')
          .select('id,handle,display_name,public_id');
      final recipient = isId
          ? await query.eq('public_id', int.parse(idText)).maybeSingle()
          : await query.eq('handle', raw.toLowerCase()).maybeSingle();
      if (recipient == null) throw AuthException(l.giftMemberNotFound);
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l.giftConfirmTitle),
          content: Text(
            l.giftConfirmPrompt(
              gift['name'].toString(),
              (recipient['display_name'] ?? recipient['handle']).toString(),
              gift['price'].toString(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.giftSend),
            ),
          ],
        ),
      );
      if (confirm != true) return;
      setState(() => _sendingGiftId = gift['id'].toString());
      await _client.rpc(
        'send_gift',
        params: {
          'p_recipient': recipient['id'],
          'p_gift_id': gift['id'],
          'p_quantity': 1,
          'p_request_id': _requestId(),
        },
      );
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l.giftSent)));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _sendingGiftId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(AppLocalizations.of(context)!.giftTitle)),
    body: _loading
        ? const Center(child: CircularProgressIndicator(color: HamsatApp.gold))
        : _error != null
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_error!),
                TextButton(
                  onPressed: _load,
                  child: Text(AppLocalizations.of(context)!.giftRetry),
                ),
              ],
            ),
          )
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _recipientController,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    labelText: AppLocalizations.of(context)!.giftRecipientLabel,
                    hintText: AppLocalizations.of(
                      context,
                    )!.giftRecipientPlaceholder,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final category in const [
                        'app',
                        'lucky',
                        'event',
                        'special',
                      ])
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(_categoryTitle(category)),
                            selected: _selectedCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
                            selectedColor: HamsatApp.gold.withValues(alpha: .2),
                            labelStyle: TextStyle(
                              color: _selectedCategory == category
                                  ? HamsatApp.gold
                                  : Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                            side: BorderSide(
                              color: _selectedCategory == category
                                  ? HamsatApp.gold
                                  : Colors.white12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: _visibleGifts.isEmpty
                      ? Center(
                          child: Text(
                            AppLocalizations.of(context)!.giftEmptyCategory,
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(12),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: .83,
                              ),
                          itemCount: _visibleGifts.length,
                          itemBuilder: (context, index) {
                            final gift = _visibleGifts[index];
                            final busy =
                                _sendingGiftId == gift['id'].toString();
                            final image = gift['image_url']?.toString();
                            return Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: HamsatApp.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white10),
                              ),
                              child: Column(
                                children: [
                                  Expanded(
                                    child: _GiftArtwork(
                                      animationUrl: gift['animation_url']
                                          ?.toString(),
                                      imageUrl: image,
                                    ),
                                  ),
                                  Text(
                                    gift['name']?.toString() ??
                                        AppLocalizations.of(
                                          context,
                                        )!.giftFallbackName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${gift['price'] ?? 0} Coins',
                                    style: const TextStyle(
                                      color: HamsatApp.gold,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      onPressed: busy
                                          ? null
                                          : () => _send(gift),
                                      child: busy
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : Text(
                                              AppLocalizations.of(
                                                context,
                                              )!.giftSend,
                                            ),
                                    ),
                                  ),
                                ],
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

class _GiftArtwork extends StatefulWidget {
  const _GiftArtwork({required this.animationUrl, required this.imageUrl});
  final String? animationUrl;
  final String? imageUrl;

  @override
  State<_GiftArtwork> createState() => _GiftArtworkState();
}

class _GiftArtworkState extends State<_GiftArtwork> {
  VideoPlayerController? _controller;
  bool _videoFailed = false;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    final url = widget.animationUrl;
    if (url == null || !url.startsWith('http')) return;
    final controller = VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();
      if (mounted) setState(() {});
    } catch (_) {
      await controller.dispose();
      if (identical(_controller, controller)) _controller = null;
      if (mounted) setState(() => _videoFailed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (!_videoFailed && controller != null && controller.value.isInitialized) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Center(
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }
    final image = widget.imageUrl;
    if (image != null && image.startsWith('http')) {
      return Image.network(
        image,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.card_giftcard, size: 48, color: HamsatApp.gold),
      );
    }
    return const Icon(Icons.card_giftcard, size: 48, color: HamsatApp.gold);
  }
}
