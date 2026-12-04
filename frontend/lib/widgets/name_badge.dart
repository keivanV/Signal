import 'package:flutter/material.dart';
import '../main.dart';

class NameBadge extends StatelessWidget {
  final String name;
  final bool blueTick;
  final String tag;
  final Color? color;
  final double size;
  const NameBadge({
    super.key,
    required this.name,
    this.blueTick = false,
    this.tag = '',
    this.color,
    this.size = 16,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = color ?? Colors.white;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: textColor, fontWeight: FontWeight.w700, fontSize: size),
          ),
        ),
        if (blueTick) ...[
          const SizedBox(width: 4),
          const Icon(Icons.verified_rounded, color: Color(0xFF53BDEB), size: 16),
        ],
        if (tag.isNotEmpty) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: tag.toLowerCase() == 'scammer' ? const Color(0xFFE85D4C) : SignalColors.blue,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(tag, style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        ],
      ],
    );
  }
}
