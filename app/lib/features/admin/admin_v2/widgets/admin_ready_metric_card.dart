import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// KPI card: square accent icon on the left, label + value (LTR).
class AdminReadyMetricCard extends StatelessWidget {
  const AdminReadyMetricCard({
    super.key,
    required this.labelKey,
    required this.valueText,
    required this.icon,
    required this.iconDiscColor,
    this.trendKey,
    this.trendUp,
  });

  final String labelKey;
  final String valueText;
  final IconData icon;
  final Color iconDiscColor;
  final String? trendKey;
  final bool? trendUp;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: Container(
        decoration: BoxDecoration(
          color: AdminUiColors.bgCard,
          borderRadius: BorderRadius.circular(AdminUiRadius.lg),
          border: Border.all(color: AdminUiColors.border),
          boxShadow: AdminUiShadows.card,
        ),
        padding: const EdgeInsets.all(AdminUiSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: iconDiscColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AdminUiRadius.sm),
              ),
              child: Icon(icon, color: iconDiscColor, size: 22),
            ),
            const SizedBox(width: AdminUiSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labelKey.tr(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AdminUiColors.textSecondary,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AdminUiSpacing.xs),
                  Text(
                    valueText,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: AdminUiColors.textPrimary,
                      height: 1.1,
                    ),
                  ),
                  if (trendKey != null && trendUp != null) ...[
                    const SizedBox(height: AdminUiSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: (trendUp!
                                ? AdminUiColors.success
                                : AdminUiColors.error)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        trendKey!.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: trendUp!
                              ? AdminUiColors.success
                              : AdminUiColors.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
