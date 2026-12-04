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

class SignalTitle extends StatefulWidget {
  final double size;
  final Color color;
  const SignalTitle({super.key, this.size = 28, this.color = const Color(0xFF7FDBFF)});

  @override
  State<SignalTitle> createState() => _SignalTitleState();
}

class _SignalTitleState extends State<SignalTitle> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 90))..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Offset _nudge() => Offset((_rng.nextDouble() - 0.5) * 1.6, (_rng.nextDouble() - 0.5) * 1.2);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Transform.translate(
              offset: _nudge(),
              child: Icon(Icons.bolt_rounded, size: widget.size * 0.85, color: widget.color),
            ),
            const SizedBox(width: 2),
            Transform.translate(
              offset: _nudge(),
              child: Text(
                'سیگنال',
                style: TextStyle(
                  fontSize: widget.size,
                  fontWeight: FontWeight.w900,
                  color: widget.color,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class LightningLogo extends StatefulWidget {
  const LightningLogo({super.key});

  @override
  State<LightningLogo> createState() => _LightningLogoState();
}

class _LightningLogoState extends State<LightningLogo> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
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
        final flash = _c.value < 0.12 ? 1 - (_c.value / 0.12) : 0.0;
        final splash = flash;
        return SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 70 + splash * 46,
                height: 70 + splash * 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFFE14A).withOpacity(0.08 + splash * 0.35),
                  boxShadow: [
                    BoxShadow(color: const Color(0xFFFFE14A).withOpacity(0.25 + splash * 0.5), blurRadius: 18 + splash * 24),
                  ],
                ),
              ),
              Icon(
                Icons.bolt_rounded,
                size: 72 + splash * 10,
                color: Color.lerp(const Color(0xFFFFE14A), Colors.white, splash)!,
                shadows: const [Shadow(color: Color(0xFFFFE14A), blurRadius: 18)],
              ),
            ],
          ),
        );
      },
    );
  }
}

class ShakeText extends StatefulWidget {
  final String text;
  final double size;
  const ShakeText(this.text, {super.key, this.size = 42});

  @override
  State<ShakeText> createState() => _ShakeTextState();
}

class _ShakeTextState extends State<ShakeText> with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  final _rng = math.Random();

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 90))..repeat();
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
        final dx = (_rng.nextDouble() - 0.5) * 2.2;
        final dy = (_rng.nextDouble() - 0.5) * 1.6;
        return Transform.translate(
          offset: Offset(dx, dy),
          child: Text(
            widget.text,
            style: TextStyle(
              fontSize: widget.size,
              fontWeight: FontWeight.w900,
              color: const Color(0xFF7FDBFF),
              letterSpacing: 2,
              shadows: const [Shadow(color: Color(0x667FDBFF), blurRadius: 12)],
            ),
          ),
        );
      },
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
            Text(widget.text, style: TextStyle(fontSize: widget.size, fontWeight: FontWeight.w900, color: const Color(0xFF7FDBFF), letterSpacing: 2, shadows: const [Shadow(color: Color(0x447FDBFF), blurRadius: 12)])),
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
    final paint = Paint()..color = const Color(0x127FDBFF)..strokeWidth = 1;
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
