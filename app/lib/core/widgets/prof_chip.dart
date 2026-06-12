import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfChipVariant { filter, selectable, removable }

/// Filter / selection / removable chip.
class ProfChip extends StatelessWidget {
  const ProfChip({
    super.key,
    required this.variant,
    required this.label,
    this.selected = false,
    this.onSelected,
    this.onDeleted,
  });

  final ProfChipVariant variant;
  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (variant == ProfChipVariant.removable) {
      return InputChip(
        label: Text(label),
        onDeleted: onDeleted,
        deleteIcon: const Icon(Icons.close, size: 18),
        backgroundColor: scheme.surfaceContainerHighest,
        side: BorderSide(color: AppColors.outlineLight.withValues(alpha: 0.5)),
      );
    }

    final bg = selected ? AppColors.primary.withValues(alpha: 0.15) : scheme.surfaceContainerHighest;
    final fg = selected ? AppColors.primary : scheme.onSurface;

    return FilterChip(
      label: Text(
        label,
        style: AppTextStyles.forLocale(
          context,
          color: fg,
          size: 13,
          weight: selected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: selected,
      onSelected: onSelected ?? (_) {},
      showCheckmark: variant == ProfChipVariant.selectable,
      selectedColor: AppColors.primary.withValues(alpha: 0.2),
      checkmarkColor: AppColors.primary,
      backgroundColor: bg,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.outlineLight.withValues(alpha: 0.6),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.small)),
    );
  }
}
