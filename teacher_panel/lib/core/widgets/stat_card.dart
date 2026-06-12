import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';
import 'status_badge.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.subtitle,
    this.trailing,
    this.trend,
  });

  final String label;
  final String value;
  final String? unit;
  final String? subtitle;
  final Widget? trailing;
  final StatTrend? trend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w500),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: AppTextStyles.stat(context)),
              if (unit != null) ...[
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    unit!,
                    style: AppTextStyles.body(context).copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ],
              if (trend != null) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        trend!.up ? Icons.trending_up : Icons.trending_down,
                        size: 14,
                        color: trend!.up ? AppColors.successFg : AppColors.dangerFg,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        trend!.label,
                        style: TextStyle(
                          fontSize: 12,
                          color: trend!.up ? AppColors.successFg : AppColors.dangerFg,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: AppTextStyles.muted(context)),
          ],
        ],
      ),
    );
  }
}

class StatTrend {
  const StatTrend({required this.up, required this.label});
  final bool up;
  final String label;
}

/// Small rounded pill suitable for "Active" / "Today: 2" — built on StatusBadge.
class StatPill extends StatelessWidget {
  const StatPill({super.key, required this.label, required this.tone});
  final String label;
  final BadgeTone tone;

  @override
  Widget build(BuildContext context) => StatusBadge(label: label, tone: tone, dot: tone == BadgeTone.success);
}
