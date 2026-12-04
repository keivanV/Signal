import 'package:flutter/material.dart';

class PoliceBotAvatar extends StatelessWidget {
  final double size;
  const PoliceBotAvatar({super.key, this.size = 52});

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: Image.asset(
        'assets/spam_bot.png',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
