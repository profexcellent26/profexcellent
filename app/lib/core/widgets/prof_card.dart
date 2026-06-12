import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfCardVariant { standard, elevated, bordered, gradient }

/// Card with 12px radius and 16px padding.
class ProfCard extends StatelessWidget {
  const ProfCard({
    super.key,
    required this.child,
    this.variant = ProfCardVariant.standard,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final Widget child;
  final ProfCardVariant variant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;

    Widget content = Padding(padding: padding, child: child);

    switch (variant) {
      case ProfCardVariant.standard:
        content = Material(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: content,
        );
        break;
      case ProfCardVariant.elevated:
        content = Material(
          elevation: 4,
          shadowColor: Colors.black26,
          color: scheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: content,
        );
        break;
      case ProfCardVariant.bordered:
        content = Container(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(
              color: isDark ? AppColors.outlineDark : AppColors.outlineLight,
            ),
          ),
          child: content,
        );
        break;
      case ProfCardVariant.gradient:
        content = Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.medium),
            gradient: const LinearGradient(
              colors: [AppColors.primary, AppColors.secondary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: content,
        );
        break;
    }

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.medium),
        child: content,
      );
    }
    return content;
  }
}
