import 'dart:math';
import 'package:flutter/material.dart';

/// Free room game: spins award play points only, never wallet currency.
class Hamsat777FruitWheelScreen extends StatefulWidget {
  const Hamsat777FruitWheelScreen({super.key, required this.roomId, required this.roomTitle});
  final String roomId;
  final String roomTitle;

  @override
  State<Hamsat777FruitWheelScreen> createState() => _Hamsat777FruitWheelScreenState();
}

class _Hamsat777FruitWheelScreenState extends State<Hamsat777FruitWheelScreen>
    with SingleTickerProviderStateMixin {
  static const gold = Color(0xFFFFD36A);
  static const segments = <_Fruit>[
    _Fruit('🍒', 'كرز', 20, Color(0xFFB51E2E)),
    _Fruit('🍉', 'بطيخ', 15, Color(0xFF7725A8)),
    _Fruit('🍋', 'ليمون', 10, Color(0xFF087DB5)),
    _Fruit('🍇', 'عنب', 25, Color(0xFF17813E)),
    _Fruit('🍊', 'برتقال', 10, Color(0xFFE58A12)),
    _Fruit('🍓', 'فراولة', 15, Color(0xFFE33B72)),
    _Fruit('⭐', 'نجمة', 30, Color(0xFF1768B5)),
    _Fruit('777', '777', 100, Color(0xFF67249A)),
  ];

  late final AnimationController _controller;
  late final Animation<double> _curve;
  final _random = Random();
  double _startAngle = 0;
  double _deltaAngle = 0;
  int _points = 0;
  int? _winner;
  bool _spinning = false;
  String _result = 'اضغط ابدأ الدوران واكتشف جائزتك';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart);
    _controller.addListener(() { if (mounted) setState(() {}); });
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        final item = segments[_winner!];
        setState(() {
          _startAngle += _deltaAngle;
          _spinning = false;
          _points += item.points;
          _result = item.emoji + ' ' + item.name + ' — +' + item.points.toString() + ' نقطة';
        });
      }
    });
  }

  Future<void> _spin() async {
    if (_spinning) return;
    final index = _random.nextInt(segments.length);
    final slice = 2 * pi / segments.length;
    final target = (2 * pi - (index + .5) * slice) % (2 * pi);
    final current = _startAngle % (2 * pi);
    _deltaAngle = 5 * 2 * pi + (target - current + 2 * pi) % (2 * pi);
    _startAngle += 0;
    _winner = index;
    _controller.reset();
    setState(() { _spinning = true; _result = 'العجلة تدور...'; });
    await _controller.forward();
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final angle = _startAngle + (_spinning ? _deltaAngle * _curve.value : 0);
    return Scaffold(
      backgroundColor: const Color(0xFF120E0A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF120E0A),
        foregroundColor: gold,
        centerTitle: true,
        title: const Text('777 فواكه الحظ'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Row(children: [
              Expanded(child: _info(Icons.card_giftcard, 'أعلى جائزة', '100 نقطة')),
              const SizedBox(width: 10),
              Expanded(child: _info(Icons.groups, 'الغرفة', widget.roomTitle)),
            ]),
            const SizedBox(height: 18),
            Center(child: SizedBox(
              width: min(MediaQuery.sizeOf(context).width - 28, 390),
              child: AspectRatio(aspectRatio: 1, child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(size: Size.infinite, painter: _WheelPainter(angle, segments)),
                  const Positioned(top: -5, child: Icon(Icons.arrow_drop_down, size: 66, color: Color(0xFFE32323))),
                  Container(
                    width: 94, height: 94,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(colors: [Color(0xFFFFE6A0), Color(0xFFB87512)]),
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                    ),
                    alignment: Alignment.center,
                    child: const Text('👑\n777', textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF8F1010), fontSize: 25, height: 1.05, fontWeight: FontWeight.w900)),
                  ),
                ],
              )),
            )),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF21170D),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: gold.withValues(alpha: .65)),
              ),
              child: Column(children: [
                Text(_result, textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFFFE8B0), fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text('رصيد نقاط الجولة: ' + _points.toString(),
                  style: const TextStyle(color: gold, fontSize: 14)),
              ]),
            ),
            const SizedBox(height: 16),
            SizedBox(height: 58, child: FilledButton.icon(
              onPressed: _spinning ? null : _spin,
              icon: Icon(_spinning ? Icons.autorenew : Icons.casino),
              label: Text(_spinning ? 'جاري الدوران...' : 'ابدأ الدوران',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFFFC34D),
                foregroundColor: const Color(0xFF321A05),
                shape: const StadiumBorder(),
              ),
            )),
            const SizedBox(height: 12),
            const Text('للتسلية داخل الغرفة: الدوران مجاني والنتائج نقاط لعب تجريبية فقط.',
              textAlign: TextAlign.center, textDirection: TextDirection.rtl,
              style: TextStyle(color: Colors.white54, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _info(IconData icon, String title, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: const Color(0xFF1B140D),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: gold.withValues(alpha: .55)),
    ),
    child: Row(children: [
      Icon(icon, color: gold, size: 23),
      const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFFFE8B0), fontWeight: FontWeight.bold)),
      ])),
    ]),
  );
}

class _Fruit {
  const _Fruit(this.emoji, this.name, this.points, this.color);
  final String emoji;
  final String name;
  final int points;
  final Color color;
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter(this.rotation, this.items);
  final double rotation;
  final List<_Fruit> items;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 10;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final slice = 2 * pi / items.length;
    canvas.drawCircle(center, radius + 6, Paint()
      ..shader = const LinearGradient(colors: [Color(0xFFFFF0B0), Color(0xFFB66B0B), Color(0xFFFFD76A)]).createShader(rect)
      ..style = PaintingStyle.stroke ..strokeWidth = 12);
    for (var i = 0; i < items.length; i++) {
      final start = -pi / 2 + i * slice + rotation;
      final item = items[i];
      canvas.drawArc(rect, start, slice, true, Paint()..color = item.color);
      canvas.drawArc(rect, start, slice, true, Paint()
        ..color = const Color(0xFFFFE6A0) ..style = PaintingStyle.stroke ..strokeWidth = 2);
      final middle = start + slice / 2;
      final pos = Offset(center.dx + cos(middle) * radius * .66, center.dy + sin(middle) * radius * .66);
      final tp = TextPainter(
        text: TextSpan(text: item.emoji, style: TextStyle(
          color: Colors.white, fontSize: item.emoji == '777' ? 26 : 34,
          fontWeight: FontWeight.w900,
          shadows: const [Shadow(color: Colors.black87, blurRadius: 5, offset: Offset(1, 2))],
        )),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(middle + pi / 2);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) => old.rotation != rotation;
}
