import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Round avatar showing first letters of a name, color-tinted from a key.
class AvatarInitials extends StatelessWidget {
  const AvatarInitials({
    super.key,
    required this.name,
    this.size = 32,
    this.tintKey,
  });

  final String name;
  final double size;
  final Object? tintKey;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentFor(tintKey ?? name);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: accent.bg,
        shape: BoxShape.circle,
      ),
      child: Text(
        _initials,
        style: TextStyle(
          color: accent.fg,
          fontWeight: FontWeight.w600,
          fontSize: size * 0.38,
        ),
      ),
    );
  }
}

/// Horizontal stack of overlapping avatars with optional "+N more".
class AvatarStack extends StatelessWidget {
  const AvatarStack({
    super.key,
    required this.names,
    this.maxVisible = 5,
    this.size = 28,
  });

  final List<String> names;
  final int maxVisible;
  final double size;

  @override
  Widget build(BuildContext context) {
    final visible = names.take(maxVisible).toList();
    final extra = names.length - visible.length;
    final overlap = size * 0.45;

    return SizedBox(
      height: size,
      child: Stack(
        children: [
          for (int i = 0; i < visible.length; i++)
            Positioned(
              left: i * (size - overlap),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(1.5),
                child: AvatarInitials(name: visible[i], size: size - 3),
              ),
            ),
          if (extra > 0)
            Positioned(
              left: visible.length * (size - overlap),
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.background,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 1.5),
                ),
                child: Text(
                  '+$extra',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: size * 0.34,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
