import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../main.dart';

class TransferFx extends StatefulWidget {
  final String name;
  final String mode; // upload | download
  final ValueNotifier<double> progress;
  final ValueNotifier<double> speed;
  final ValueNotifier<bool> done;
  const TransferFx({
    super.key,
    required this.name,
    required this.mode,
    required this.progress,
    required this.speed,
    required this.done,
  });

  @override
  State<TransferFx> createState() => _TransferFxState();
}

class _TransferFxState extends State<TransferFx> with TickerProviderStateMixin {
  late final AnimationController _spin;
  late final AnimationController _burst;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
    _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    widget.done.addListener(_onDone);
  }

  void _onDone() {
    if (widget.done.value) _burst.forward(from: 0);
  }

  @override
  void dispose() {
    widget.done.removeListener(_onDone);
    _spin.dispose();
    _burst.dispose();
    super.dispose();
  }

  String _speed(double bps) {
    if (bps >= 1024 * 1024) return '${(bps / 1024 / 1024).toStringAsFixed(1)} MB/s';
    if (bps >= 1024) return '${(bps / 1024).toStringAsFixed(0)} KB/s';
    return '${bps.toStringAsFixed(0)} B/s';
  }

  @override
  Widget build(BuildContext context) {
    final upload = widget.mode == 'upload';
    return Material(
      color: Colors.black54,
      child: Center(
        child: ValueListenableBuilder<bool>(
          valueListenable: widget.done,
          builder: (_, finished, __) {
            return AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 300,
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
              decoration: BoxDecoration(
                color: const Color(0xFF17212B),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: (finished ? const Color(0xFF3DDC97) : SignalColors.blue).withOpacity(0.5)),
                boxShadow: [
                  BoxShadow(
                    color: (finished ? const Color(0xFF3DDC97) : SignalColors.blue).withOpacity(0.4),
                    blurRadius: finished ? 36 : 28,
                  ),
                ],
              ),
              child: ValueListenableBuilder<double>(
                valueListenable: widget.progress,
                builder: (_, p, __) => ValueListenableBuilder<double>(
                  valueListenable: widget.speed,
                  builder: (_, s, __) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 128,
                        height: 128,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([_spin, _burst]),
                          builder: (_, __) => CustomPaint(
                            painter: _RingPainter(
                              progress: p,
                              spin: _spin.value,
                              done: finished,
                              burst: _burst.value,
                              upload: upload,
                            ),
                            child: Center(
                              child: finished
                                  ? ScaleTransition(
                                      scale: Tween(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _burst, curve: Curves.elasticOut)),
                                      child: const Icon(Icons.check_rounded, color: Color(0xFF3DDC97), size: 48),
                                    )
                                  : Icon(upload ? Icons.cloud_upload_rounded : Icons.cloud_download_rounded, color: Colors.white, size: 28),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        finished ? (upload ? 'آپلود تمام شد' : 'دانلود تمام شد') : (upload ? 'در حال آپلود' : 'در حال دانلود'),
                        style: TextStyle(
                          color: finished ? const Color(0xFF3DDC97) : Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(widget.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: SignalColors.muted)),
                      const SizedBox(height: 8),
                      Text(
                        finished ? '۱۰۰٪' : '${(p * 100).clamp(0, 100).toStringAsFixed(0)}%  ·  ${_speed(s)}',
                        style: const TextStyle(color: SignalColors.blue, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  final double spin;
  final bool done;
  final double burst;
  final bool upload;
  _RingPainter({required this.progress, required this.spin, required this.done, required this.burst, required this.upload});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 10;
    canvas.drawCircle(c, r, Paint()..style = PaintingStyle.stroke..strokeWidth = 8..color = Colors.white12);
    final color = done ? const Color(0xFF3DDC97) : (upload ? const Color(0xFF7C5CFF) : const Color(0xFF2AABEE));
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(Rect.fromCircle(center: c, radius: r), -math.pi / 2, math.pi * 2 * progress.clamp(0, 1), false, arc);
    if (!done) {
      final a = spin * math.pi * 2;
      canvas.drawCircle(Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r), 6, Paint()..color = color.withOpacity(0.45));
    } else {
      for (var i = 0; i < 10; i++) {
        final a = (i / 10) * math.pi * 2;
        final dist = 18 + burst * 46;
        canvas.drawCircle(
          Offset(c.dx + math.cos(a) * dist, c.dy + math.sin(a) * dist),
          3.2 * (1 - burst * 0.4),
          Paint()..color = const Color(0xFF3DDC97).withOpacity(1 - burst),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => true;
}
