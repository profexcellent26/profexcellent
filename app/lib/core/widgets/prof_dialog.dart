import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';

enum ProfDialogVariant { info, confirm, warning, success, error }

/// Themed alert / confirm dialogs.
class ProfDialog extends StatelessWidget {
  const ProfDialog({
    super.key,
    required this.variant,
    required this.title,
    required this.message,
    this.confirmLabel,
    this.cancelLabel,
    this.onConfirm,
    this.onCancel,
  });

  final ProfDialogVariant variant;
  final String title;
  final String message;
  final String? confirmLabel;
  final String? cancelLabel;
  final VoidCallback? onConfirm;
  final VoidCallback? onCancel;

  static Future<T?> show<T>(
    BuildContext context, {
    required ProfDialogVariant variant,
    required String title,
    required String message,
    String? confirmLabel,
    String? cancelLabel,
    VoidCallback? onConfirm,
    bool barrierDismissible = true,
  }) {
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (ctx) => ProfDialog(
        variant: variant,
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        onConfirm: onConfirm ?? () => Navigator.of(ctx).pop(true),
        onCancel: () => Navigator.of(ctx).pop(false),
      ),
    );
  }

  IconData get _icon {
    return switch (variant) {
      ProfDialogVariant.info => Icons.info_outline,
      ProfDialogVariant.confirm => Icons.help_outline,
      ProfDialogVariant.warning => Icons.warning_amber_rounded,
      ProfDialogVariant.success => Icons.check_circle_outline,
      ProfDialogVariant.error => Icons.error_outline,
    };
  }

  Color get _accent {
    return switch (variant) {
      ProfDialogVariant.info => AppColors.secondary,
      ProfDialogVariant.confirm => AppColors.primary,
      ProfDialogVariant.warning => AppColors.warning,
      ProfDialogVariant.success => AppColors.success,
      ProfDialogVariant.error => AppColors.error,
    };
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showCancel = variant == ProfDialogVariant.confirm && cancelLabel != null;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.large)),
      title: Row(
        children: [
          Icon(_icon, color: _accent),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: AppTextStyles.heading3(scheme.onSurface),
            ),
          ),
        ],
      ),
      content: Text(
        message,
        style: AppTextStyles.body(scheme.onSurface.withValues(alpha: 0.85)),
      ),
      actions: [
        if (showCancel)
          ProfButton(
            label: cancelLabel!,
            variant: ProfButtonVariant.text,
            onPressed: onCancel,
          ),
        if (confirmLabel != null)
          ProfButton(
            label: confirmLabel!,
            variant: ProfButtonVariant.primary,
            onPressed: onConfirm,
          ),
      ],
    );
  }
}
