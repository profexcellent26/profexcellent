import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';

/// KPI card with icon, value, optional trend.
class ProfStatCard extends StatelessWidget {
  const ProfStatCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.trendPercent,
    this.trendUp,
    this.backgroundColor,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final double? trendPercent;
  final bool? trendUp;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ProfCard(
      variant: ProfCardVariant.bordered,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: ColoredBox(
        color: backgroundColor ?? Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                const Spacer(),
                if (trendPercent != null && trendUp != null)
                  Row(
                    children: [
                      Icon(
                        trendUp! ? Icons.trending_up : Icons.trending_down,
                        size: 18,
                        color: trendUp! ? AppColors.success : AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.xxs),
                      Text(
                        '${trendPercent!.abs().toStringAsFixed(1)}%',
                        style: AppTextStyles.forLocale(
                          context,
                          color: trendUp! ? AppColors.success : AppColors.error,
                          size: 12,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              value,
              style: AppTextStyles.heading2(scheme.onSurface),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              style: AppTextStyles.caption(scheme.onSurface.withValues(alpha: 0.65)),
            ),
          ],
        ),
      ),
    );
  }
}

