import 'package:flutter/material.dart';

/// Four-strip palette aligned with teacher panel accents (purple-forward brand).
Color studentSubjectStripColor(int colorIndex) {
  const colors = <Color>[
    Color(0xFF534AB7),
    Color(0xFF1976D2),
    Color(0xFF00897B),
    Color(0xFFE65100),
  ];
  if (colors.isEmpty) return const Color(0xFF534AB7);
  return colors[colorIndex.abs() % colors.length];
}
