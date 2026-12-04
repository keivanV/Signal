import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../main.dart';

class SignalMark extends StatefulWidget {
  final double size;
  const SignalMark({super.key, this.size = 148});

  @override
  State<SignalMark> createState() => _SignalMarkState();
}

class _SignalMarkState extends State<SignalMark> with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  }

  @override
  void dispose() {
    _spin.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spin, _pulse]),
        builder: (context, _) {
          final t = _spin.value;
          // CSS-style multi-stop: 0 → 0.5 grow, 0.5 → 1 shrink
          final p = _pulse.value < 0.5 ? _pulse.value * 2 : (1 - _pulse.value) * 2;
          return CustomPaint(
            painter: _MarkPainter(spin: t, pulse: p),
            child: Center(
              child: Transform.rotate(
                angle: math.sin(t * math.pi * 2) * 0.18,
                child: Transform.scale(
                  scale: 0.92 + p * 0.1,
                  child: Container(
                    width: widget.size * 0.42,
                    height: widget.size * 0.42,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF5CC8FF), SignalColors.blue, SignalColors.blueDeep],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: SignalColors.blue.withOpacity(0.45 + p * 0.25),
                          blurRadius: 22 + p * 16,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 34),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  final double spin;
  final double pulse;
  _MarkPainter({required this.spin, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;

    for (var i = 0; i < 3; i++) {
      final wave = (pulse + i * 0.28) % 1;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = SignalColors.blue.withOpacity((1 - wave) * 0.45);
      canvas.drawCircle(c, r * (0.42 + wave * 0.55), paint);
    }

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = SweepGradient(
        colors: [
          SignalColors.blue.withOpacity(0.05),
          SignalColors.blue,
          const Color(0xFF7AD7FF),
          SignalColors.blue.withOpacity(0.05),
        ],
        transform: GradientRotation(spin * math.pi * 2),
      ).createShader(Rect.fromCircle(center: c, radius: r * 0.72));
    canvas.drawCircle(c, r * 0.72, ring);

    final ring2 = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = const Color(0xFF7AD7FF).withOpacity(0.55);
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r * 0.58),
      -spin * math.pi * 2,
      math.pi * 1.3,
      false,
      ring2,
    );

    for (var i = 0; i < 6; i++) {
      final a = spin * math.pi * 2 + i * math.pi / 3;
      final orbit = r * (0.62 + (i.isEven ? 0.08 : 0));
      final dot = Offset(c.dx + math.cos(a) * orbit, c.dy + math.sin(a) * orbit);
      canvas.drawCircle(
        dot,
        i.isEven ? 3.4 : 2.2,
        Paint()..color = i.isEven ? Colors.white : const Color(0xFFBDEBFF),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MarkPainter old) => old.spin != spin || old.pulse != pulse;
}
