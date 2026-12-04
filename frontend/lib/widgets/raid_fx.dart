import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../main.dart';

class RaidBackdrop extends StatelessWidget {
  final Widget child;
  const RaidBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: Color(0xFF050505))),
        const Positioned.fill(child: CustomPaint(painter: _GridPainter())),
        child,
        const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _ScanPainter()))),
      ],
    );
  }
}

class GlitchText extends StatefulWidget {
  final String text;
  final double size;
  const GlitchText(this.text, {super.key, this.size = 42});

  @override
  State<GlitchText> createState() => _GlitchTextState();
}

class _GlitchTextState extends State<GlitchText> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final kick = _rng.nextDouble() > 0.82;
        final dx = kick ? (_rng.nextDouble() - 0.5) * 6 : 0.0;
        return Stack(
          children: [
            Transform.translate(
              offset: Offset(dx - 2, 0),
              child: Text(widget.text, style: TextStyle(fontSize: widget.size, fontWeight: FontWeight.w900, color: const Color(0x66FF003C), letterSpacing: 2)),
            ),
            Transform.translate(
              offset: Offset(-dx + 2, 0),
              child: Text(widget.text, style: TextStyle(fontSize: widget.size, fontWeight: FontWeight.w900, color: const Color(0x6600F0FF), letterSpacing: 2)),
            ),
            Text(widget.text, style: TextStyle(fontSize: widget.size, fontWeight: FontWeight.w900, color: SignalColors.blue, letterSpacing: 2, shadows: const [Shadow(color: Color(0x8800FF41), blurRadius: 16)])),
          ],
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x1400FF41)..strokeWidth = 1;
    const step = 28.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ScanPainter extends CustomPainter {
  const _ScanPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x1200FF41);
    for (double y = 0; y < size.height; y += 4) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 1), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
