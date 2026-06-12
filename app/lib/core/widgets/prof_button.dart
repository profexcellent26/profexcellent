import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfButtonVariant { primary, secondary, outlined, text }

/// Primary action button — supports loading, icons, full width.
class ProfButton extends StatelessWidget {
  const ProfButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = ProfButtonVariant.primary,
    this.isLoading = false,
    this.fullWidth = false,
    this.leading,
  });

  final String label;
  final VoidCallback? onPressed;
  final ProfButtonVariant variant;
  final bool isLoading;
  final bool fullWidth;
  final Widget? leading;

  bool get _disabled => onPressed == null || isLoading;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final child = isLoading
        ? SizedBox(
            height: AppSpacing.xl,
            width: AppSpacing.xl,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: variant == ProfButtonVariant.primary || variant == ProfButtonVariant.secondary
                  ? scheme.onPrimary
                  : AppColors.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.forLocale(
                    context,
                    color: _labelColor(scheme),
                    size: 14,
                    weight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

    Widget button;
    switch (variant) {
      case ProfButtonVariant.primary:
        button = FilledButton(
          onPressed: _disabled ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
          ),
          child: child,
        );
        break;
      case ProfButtonVariant.secondary:
        button = FilledButton(
          onPressed: _disabled ? null : onPressed,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.secondary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.secondary.withValues(alpha: 0.4),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
          ),
          child: child,
        );
        break;
      case ProfButtonVariant.outlined:
        button = OutlinedButton(
          onPressed: _disabled ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
          ),
          child: child,
        );
        break;
      case ProfButtonVariant.text:
        button = TextButton(
          onPressed: _disabled ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
          ),
          child: child,
        );
        break;
    }

    if (fullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }

  Color _labelColor(ColorScheme scheme) {
    if (isLoading) {
      return variant == ProfButtonVariant.primary || variant == ProfButtonVariant.secondary
          ? scheme.onPrimary
          : AppColors.primary;
    }
    switch (variant) {
      case ProfButtonVariant.primary:
      case ProfButtonVariant.secondary:
        return Colors.white;
      case ProfButtonVariant.outlined:
      case ProfButtonVariant.text:
        return AppColors.primary;
    }
  }
}
