import 'package:flutter/material.dart';

import '../utils/media_url.dart';
import 'avatar_initials.dart';

/// Teacher profile photo with initials fallback.
class TeacherAvatar extends StatelessWidget {
  const TeacherAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.size = 32,
    this.tintKey,
  });

  final String name;
  final String? photoUrl;
  final double size;
  final Object? tintKey;

  @override
  Widget build(BuildContext context) {
    final resolved = resolveMediaUrl(photoUrl);
    if (resolved == null) {
      return AvatarInitials(name: name, size: size, tintKey: tintKey ?? name);
    }

    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          resolved,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => AvatarInitials(
            name: name,
            size: size,
            tintKey: tintKey ?? name,
          ),
        ),
      ),
    );
  }
}
