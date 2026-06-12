import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfAvatarSize { small, medium, large, xlarge }

enum ProfAvatarStatus { none, online, offline, busy }

/// Avatar with image, initials fallback, optional status dot.
class ProfAvatar extends StatelessWidget {
  const ProfAvatar({
    super.key,
    this.imageUrl,
    required this.initials,
    this.size = ProfAvatarSize.medium,
    this.status = ProfAvatarStatus.none,
  });

  final String? imageUrl;
  final String initials;
  final ProfAvatarSize size;
  final ProfAvatarStatus status;

  double get _dim {
    switch (size) {
      case ProfAvatarSize.small:
        return 32;
      case ProfAvatarSize.medium:
        return 48;
      case ProfAvatarSize.large:
        return 72;
      case ProfAvatarSize.xlarge:
        return 96;
    }
  }

  double get _dotSize => size == ProfAvatarSize.small ? 8 : 10;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = AppColors.primary.withValues(alpha: 0.85);
    final initialsStyle = AppTextStyles.forLocale(
      context,
      color: Colors.white,
      size: _dim * 0.35,
      weight: FontWeight.w600,
    );

    Widget circle = ClipOval(
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              width: _dim,
              height: _dim,
              fit: BoxFit.cover,
              placeholder: (_, __) => Container(
                width: _dim,
                height: _dim,
                color: scheme.surfaceContainerHighest,
                child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              errorWidget: (_, __, ___) => _initialsBox(bg, initialsStyle),
            )
          : _initialsBox(bg, initialsStyle),
    );

    if (status == ProfAvatarStatus.none) {
      return SizedBox(width: _dim, height: _dim, child: circle);
    }

    final statusColor = switch (status) {
      ProfAvatarStatus.online => AppColors.success,
      ProfAvatarStatus.offline => AppColors.outlineDark,
      ProfAvatarStatus.busy => AppColors.warning,
      ProfAvatarStatus.none => Colors.transparent,
    };

    return SizedBox(
      width: _dim + 2,
      height: _dim + 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(child: circle),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: _dotSize,
              height: _dotSize,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
                border: Border.all(color: scheme.surface, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _initialsBox(Color bg, TextStyle style) {
    return Container(
      width: _dim,
      height: _dim,
      color: bg,
      alignment: Alignment.center,
      child: Text(
        initials.length > 2 ? initials.substring(0, 2).toUpperCase() : initials.toUpperCase(),
        style: style,
      ),
    );
  }
}
