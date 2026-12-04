import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../main.dart';

enum ToastKind { info, success, warning, danger }

class SignalToast {
  static void show(
    BuildContext context, {
    required String title,
    required String body,
    ToastKind kind = ToastKind.info,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        duration: const Duration(seconds: 4),
        content: _ToastCard(title: title, body: body, kind: kind),
      ),
    );
  }
}

class StatusCard extends StatelessWidget {
  final String title;
  final String body;
  final ToastKind kind;
  const StatusCard({super.key, required this.title, required this.body, this.kind = ToastKind.danger});

  @override
  Widget build(BuildContext context) {
    return _ToastCard(title: title, body: body, kind: kind);
  }
}

class _ToastCard extends StatelessWidget {
  final String title;
  final String body;
  final ToastKind kind;
  const _ToastCard({required this.title, required this.body, required this.kind});

  _Tone get tone {
    switch (kind) {
      case ToastKind.success:
        return const _Tone(Color(0xFF143528), Color(0xFF3DDC97), Icons.check_circle_rounded);
      case ToastKind.warning:
        return const _Tone(Color(0xFF3A2A12), Color(0xFFFFC14D), Icons.warning_rounded);
      case ToastKind.danger:
        return const _Tone(Color(0xFF3A1820), Color(0xFFFF6B6B), Icons.lock_rounded);
      case ToastKind.info:
        return const _Tone(Color(0xFF1B3A57), Color(0xFF5CC8FF), Icons.notifications_active_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = tone;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [t.bg, const Color(0xFF102433)]),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: t.accent.withOpacity(0.7)),
        boxShadow: [BoxShadow(color: t.accent.withOpacity(0.35), blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(shape: BoxShape.circle, color: t.accent),
            child: Icon(t.icon, color: Colors.white),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
                begin: const Offset(1, 1),
                end: const Offset(1.08, 1.08),
                duration: 700.ms,
              ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(body, style: const TextStyle(color: Color(0xFFD5E6F2))),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 220.ms).slideY(begin: 0.35, curve: Curves.easeOutBack).shimmer(delay: 300.ms, duration: 900.ms);
  }
}

class _Tone {
  final Color bg;
  final Color accent;
  final IconData icon;
  const _Tone(this.bg, this.accent, this.icon);
}
