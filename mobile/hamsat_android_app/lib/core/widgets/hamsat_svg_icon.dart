import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders an original HAMSAT symbol from the migrated SVG sprite.
class HamsatSvgIcon extends StatelessWidget {
  const HamsatSvgIcon({super.key, required this.name, this.size = 24});
  final String name;
  final double size;
  static final Future<String> _sprite = rootBundle.loadString('assets/icons/hamsat-icons.svg');

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: _sprite,
        builder: (context, snapshot) {
          if (!snapshot.hasData) return SizedBox(width: size, height: size);
          final source = snapshot.data!;
          final defs = RegExp(r'<defs>[\\s\\S]*?</defs>').firstMatch(source)?.group(0) ?? '';
          final symbol = RegExp('<symbol id="' + RegExp.escape(name) + r'"[^>]*>([\\s\\S]*?)</symbol>')
              .firstMatch(source)?.group(1);
          if (symbol == null) return SizedBox(width: size, height: size);
          final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">$defs$symbol</svg>';
          return SvgPicture.string(svg, width: size, height: size, fit: BoxFit.contain);
        },
      );
}
