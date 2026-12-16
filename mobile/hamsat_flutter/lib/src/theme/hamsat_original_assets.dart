import 'package:flutter/material.dart';

/// Loads the exact original HAMSAT artwork from the immutable official-web
/// source revision. Large catalogs stay remote instead of inflating the APK.
abstract final class HamsatOriginalAssets {
  static const sourceRevision = '756e618299795c46fb815ffe40c7d27e0d9ae9ee';
  static const _base =
      'https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/$sourceRevision/';

  static String url(String sourcePath) {
    final normalized = sourcePath.replaceFirst(RegExp(r'^/+'), '');
    return _base + normalized.split('/').map(Uri.encodeComponent).join('/');
  }

  static const emojiIds = <String>[
    'hs01',
    'hs02',
    'hs03',
    'hs04',
    'hs05',
    'hs06',
    'hs07',
    'hs08',
    'hs09',
    'hs10',
    'hs11',
    'hs12',
    'hs13',
    'hs14',
    'hs15',
    'hs16',
    'hs17',
    'hs18',
    'hs19',
  ];

  static String emojiPath(String id) {
    final number = int.tryParse(id.replaceFirst('hs', ''));
    if (number == null || number < 1 || number > 19) {
      throw ArgumentError.value(id, 'id', 'Unknown HAMSAT emoji ID');
    }
    const files = <String>[
      'Picsart_26-12-08_16-37-10-808.png',
      'Picsart_26-12-08_16-37-58-716.png',
      'Picsart_26-12-08_16-38-38-611.png',
      'Picsart_26-12-08_16-39-15-707.png',
      'Picsart_26-12-08_16-40-20-219.png',
      'Picsart_26-12-08_16-41-18-163.png',
      'Picsart_26-12-08_16-42-05-295.png',
      'Picsart_26-12-08_16-42-23-721.png',
      'Picsart_26-12-08_16-42-43-448.png',
      'Picsart_26-12-08_16-43-04-484.png',
      'Picsart_26-12-08_16-43-20-435.png',
      'Picsart_26-12-08_16-44-04-111.png',
      'Picsart_26-12-08_16-44-50-343.png',
      'Picsart_26-12-08_16-45-24-486.png',
      'Picsart_26-12-08_16-48-10-336.png',
      'Picsart_26-12-08_16-49-08-835.png',
      'Picsart_26-12-08_16-49-48-655.png',
      'Picsart_26-12-08_16-50-33-877.png',
      'Picsart_26-12-08_16-51-26-853.png',
    ];
    return 'HAMSAT_ICON_UPLOAD/emojis/${files[number - 1]}';
  }
}

class HamsatOriginalAssetImage extends StatelessWidget {
  const HamsatOriginalAssetImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.contain,
  });

  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => Image.network(
    HamsatOriginalAssets.url(path),
    width: width,
    height: height,
    fit: fit,
    filterQuality: FilterQuality.medium,
    errorBuilder: (_, __, ___) => const Icon(
      Icons.image_not_supported_outlined,
      color: Colors.white38,
      size: 26,
    ),
    loadingBuilder: (context, child, progress) => progress == null
        ? child
        : SizedBox(
            width: width,
            height: height,
            child: const Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 1.5),
              ),
            ),
          ),
  );
}
