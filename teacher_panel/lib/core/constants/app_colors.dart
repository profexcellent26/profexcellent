import 'package:flutter/material.dart';

/// Centralised color palette — every screen must import from here, never hard-code.
abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF534AB7);
  static const Color primarySoft = Color(0xFFEEEDFE);

  // Surfaces
  static const Color background = Color(0xFFF5F4F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFEBEBEB);
  static const Color hover = Color(0xFFF5F4F8);

  // Text
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B6B80);
  static const Color textMuted = Color(0xFFA0A0B0);

  // Semantic
  static const Color successFg = Color(0xFF3B6D11);
  static const Color successBg = Color(0xFFEAF3DE);
  static const Color warningFg = Color(0xFF854F0B);
  static const Color warningBg = Color(0xFFFAEEDA);
  static const Color dangerFg = Color(0xFFA32D2D);
  static const Color dangerBg = Color(0xFFFCEBEB);

  // Group accents (cycle through these by group hash)
  static const List<GroupAccent> groupAccents = [
    GroupAccent(bg: Color(0xFFEEEDFE), fg: Color(0xFF534AB7)),
    GroupAccent(bg: Color(0xFFE1F5EE), fg: Color(0xFF0F6E56)),
    GroupAccent(bg: Color(0xFFE6F1FB), fg: Color(0xFF185FA5)),
    GroupAccent(bg: Color(0xFFFAECE7), fg: Color(0xFF993C1D)),
  ];

  static GroupAccent accentFor(Object key) {
    final hash = key.hashCode.abs();
    return groupAccents[hash % groupAccents.length];
  }
}

class GroupAccent {
  const GroupAccent({required this.bg, required this.fg});

  final Color bg;
  final Color fg;
}
