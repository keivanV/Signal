import 'dart:math' as math;
import 'package:flutter/material.dart';

class ArcadeField extends StatefulWidget {
  const ArcadeField({super.key});

  @override
  State<ArcadeField> createState() => _ArcadeFieldState();
}

class _ArcadeFieldState extends State<ArcadeField> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rng = math.Random(11);
  late final List<_EdgeDot> _dots;

  @override
  void initState() {
    super.initState();
    _dots = List.generate(14, (i) => _EdgeDot.random(_rng, i));
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 10))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(painter: _EdgePainter(_dots, _c.value)),
        ),
      ),
    );
  }
}

class _EdgeDot {
  final Color color;
  final double start;
  final double speed;
  final double radius;
  _EdgeDot(this.color, this.start, this.speed, this.radius);

  factory _EdgeDot.random(math.Random rng, int i) {
    const colors = [
      Color(0xFFFFE14A),
      Color(0xFFFF4D9A),
      Color(0xFF3DE4FF),
      Color(0xFFFF7A33),
      Color(0xFFC792FF),
      Color(0xFF5DFFB0),
      Color(0xFFFF4D4D),
      Color(0xFF8AB4FF),
    ];
    return _EdgeDot(
      colors[i % colors.length],
      rng.nextDouble(),
      (rng.nextBool() ? 1 : -1) * (0.08 + rng.nextDouble() * 0.18),
      4 + rng.nextDouble() * 3,
    );
  }

  double progress(double t) => (start + speed * t) % 1.0;
}

class _EdgePainter extends CustomPainter {
  final List<_EdgeDot> dots;
  final double t;
  _EdgePainter(this.dots, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    const margin = 28.0;
    final rect = Rect.fromLTWH(margin, margin, size.width - margin * 2, size.height - margin * 2);
    final frame = Paint()
      ..color = const Color(0x337FDBFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawRect(rect, frame);

    final perimeter = (rect.width + rect.height) * 2;
    for (final dot in dots) {
      var p = dot.progress(t);
      if (p < 0) p += 1;
      final distance = p * perimeter;
      final point = _pointOnRect(rect, distance);
      canvas.drawCircle(point, dot.radius + 3, Paint()..color = dot.color.withOpacity(0.25));
      canvas.drawCircle(point, dot.radius, Paint()..color = dot.color);
    }
  }

  Offset _pointOnRect(Rect rect, double distance) {
    final w = rect.width;
    final h = rect.height;
    if (distance <= w) return Offset(rect.left + distance, rect.top);
    distance -= w;
    if (distance <= h) return Offset(rect.right, rect.top + distance);
    distance -= h;
    if (distance <= w) return Offset(rect.right - distance, rect.bottom);
    distance -= w;
    return Offset(rect.left, rect.bottom - distance);
  }

  @override
  bool shouldRepaint(covariant _EdgePainter old) => true;
}
