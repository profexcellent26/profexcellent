import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

enum BadgeTone { success, warning, danger, primary, neutral }

/// Pill-shaped status badge with optional leading dot.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = BadgeTone.neutral,
    this.dot = false,
    this.icon,
  });

  final String label;
  final BadgeTone tone;
  final bool dot;
  final IconData? icon;

  static const _palette = <BadgeTone, ({Color bg, Color fg})>{
    BadgeTone.success: (bg: AppColors.successBg, fg: AppColors.successFg),
    BadgeTone.warning: (bg: AppColors.warningBg, fg: AppColors.warningFg),
    BadgeTone.danger: (bg: AppColors.dangerBg, fg: AppColors.dangerFg),
    BadgeTone.primary: (bg: AppColors.primarySoft, fg: AppColors.primary),
    BadgeTone.neutral: (bg: AppColors.background, fg: AppColors.textSecondary),
  };

  @override
  Widget build(BuildContext context) {
    final p = _palette[tone]!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: p.fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          if (icon != null) ...[
            Icon(icon, size: 12, color: p.fg),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: p.fg,
            ),
          ),
        ],
      ),
    );
  }
}
