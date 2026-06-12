import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Consistent error surface with optional retry (lists, shell content, tabs).
class AdminErrorState extends StatelessWidget {
  const AdminErrorState({
    super.key,
    required this.title,
    this.subtitle,
    this.onRetry,
    this.retryLabelKey = 'app.retry',
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onRetry;
  final String retryLabelKey;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AdminUiSpacing.lg,
          vertical: AdminUiSpacing.xl,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AdminUiColors.errorMuted,
                  border: Border.all(
                    color: AdminUiColors.error.withValues(alpha: 0.22),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AdminUiColors.error.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.cloud_off_outlined,
                  size: 32,
                  color: AdminUiColors.error.withValues(alpha: 0.9),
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
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: AdminUiSpacing.sm),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: AdminUiColors.textSecondary,
                  ),
                ),
              ],
              if (onRetry != null) ...[
                const SizedBox(height: AdminUiSpacing.xl),
                OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(retryLabelKey.tr()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
