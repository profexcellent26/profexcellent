import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Centered empty state aligned with the admin design system (premium SaaS density).
class AdminEmptyState extends StatelessWidget {
  const AdminEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.maxContentWidth = 440,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AdminUiSpacing.lg,
          vertical: AdminUiSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxContentWidth),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AdminUiColors.primaryLight,
                      AdminUiColors.primaryLight.withValues(alpha: 0.35),
                    ],
                  ),
                  boxShadow: AdminUiShadows.emptyStateIcon,
                ),
                alignment: Alignment.center,
                child: Icon(
                  icon,
                  size: 32,
                  color: AdminUiColors.primary.withValues(alpha: 0.88),
                ),
              ),
              const SizedBox(height: AdminUiSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.28,
                  height: 1.25,
                  color: AdminUiColors.textPrimary,
                ),
              ),
              const SizedBox(height: AdminUiSpacing.sm),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  height: 1.5,
                  color: AdminUiColors.textSecondary,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: AdminUiSpacing.xl),
                FilledButton(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
