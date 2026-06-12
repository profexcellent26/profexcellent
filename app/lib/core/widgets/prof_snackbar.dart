import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfSnackbarVariant { success, error, warning, info }

/// Snackbar with colored leading border and icon.
class ProfSnackbar {
  static void show(
    BuildContext context, {
    required ProfSnackbarVariant variant,
    required String message,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final (color, icon) = switch (variant) {
      ProfSnackbarVariant.success => (AppColors.success, Icons.check_circle_outline),
      ProfSnackbarVariant.error => (AppColors.error, Icons.error_outline),
      ProfSnackbarVariant.warning => (AppColors.warning, Icons.warning_amber_rounded),
      ProfSnackbarVariant.info => (AppColors.secondary, Icons.info_outline),
    };

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.small),
          side: BorderSide(color: color, width: 4),
        ),
        content: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.forLocale(
                  context,
                  color: scheme.onSurface,
                  size: 14,
                  weight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
