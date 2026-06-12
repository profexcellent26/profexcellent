import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Square colored icon used for groups & subjects in lists/grids.
///
/// Render priority: `glyph` (string symbol/emoji) → `icon` (Material) →
/// first letter of `label`. Color tint is derived from `tintKey ?? label`.
class GroupIcon extends StatelessWidget {
  const GroupIcon({
    super.key,
    required this.label,
    this.icon,
    this.glyph,
    this.size = 36,
    this.tintKey,
  });

  final String label;
  final IconData? icon;
  final String? glyph;
  final double size;
  final Object? tintKey;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(tintKey ?? label);

    Widget child;
    if (glyph != null && glyph!.isNotEmpty) {
      child = Text(
        glyph!,
        style: TextStyle(
          color: accent.fg,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.5,
          height: 1.0,
        ),
      );
    } else if (icon != null) {
      child = Icon(icon, color: accent.fg, size: size * 0.5);
    } else {
      child = Text(
        label.characters.first.toUpperCase(),
        style: TextStyle(
          color: accent.fg,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.42,
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.bg,
        borderRadius: BorderRadius.circular(size * 0.25),
      ),
      child: child,
    );
  }
}

/// Tiny solid dot used in lists (e.g. live sessions, attendance recents).
class GroupDot extends StatelessWidget {
  const GroupDot({super.key, required this.tintKey, this.size = 8});

  final Object tintKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(tintKey);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: accent.fg, shape: BoxShape.circle),
    );
  }
}
