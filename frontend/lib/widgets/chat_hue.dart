import 'package:flutter/material.dart';

class ChatHue {
  static const palette = <Color>[
    Color(0xFF7FDBFF),
    Color(0xFFC792EA),
    Color(0xFFE6B450),
    Color(0xFF5FD0A5),
    Color(0xFFF07178),
    Color(0xFF82AAFF),
    Color(0xFFF78C6C),
    Color(0xFF89DDFF),
  ];

  static Color of(String name) {
    var hash = 0;
    for (final unit in name.codeUnits) {
      hash = (hash * 33 + unit) & 0x7fffffff;
    }
    return palette[hash % palette.length];
  }
}
