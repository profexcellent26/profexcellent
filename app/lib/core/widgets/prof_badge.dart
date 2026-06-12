import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfStatusBadgeType { active, inactive, pending }

enum _ProfBadgeKind { count, status, role }

/// Notification count, status pill, or role chip.
class ProfBadge extends StatelessWidget {
  const ProfBadge.count({
    super.key,
    required this.count,
    this.max = 99,
  })  : _kind = _ProfBadgeKind.count,
        label = null,
        statusType = null,
        roleKey = null;

  const ProfBadge.status({
    super.key,
    required this.label,
    required this.statusType,
  })  : _kind = _ProfBadgeKind.status,
        count = null,
        max = null,
        roleKey = null;

  const ProfBadge.role({
    super.key,
    required this.label,
    required this.roleKey,
  })  : _kind = _ProfBadgeKind.role,
        count = null,
        max = null,
        statusType = null;

  final _ProfBadgeKind _kind;
  final int? count;
  final int? max;
  final String? label;
  final ProfStatusBadgeType? statusType;
  final String? roleKey;

  @override
  Widget build(BuildContext context) {
    if (_kind == _ProfBadgeKind.count && count != null) {
      final v = count! > (max ?? 99) ? '${max}+' : '$count';
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(AppRadius.xlarge),
        ),
        constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
        child: Text(
          v,
          textAlign: TextAlign.center,
          style: AppTextStyles.forLocale(
            context,
            color: Colors.white,
            size: 10,
            weight: FontWeight.w700,
          ),
        ),
      );
    }

    if (_kind == _ProfBadgeKind.status && label != null && statusType != null) {
      final color = switch (statusType!) {
        ProfStatusBadgeType.active => AppColors.success,
        ProfStatusBadgeType.inactive => AppColors.outlineDark,
        ProfStatusBadgeType.pending => AppColors.warning,
      };
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.small),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Text(
          label!,
          style: AppTextStyles.forLocale(
            context,
            color: color,
            size: 12,
            weight: FontWeight.w600,
          ),
        ),
      );
    }

    if (_kind == _ProfBadgeKind.role && label != null && roleKey != null) {
      final roleColor = _roleColor(roleKey!);
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
        decoration: BoxDecoration(
          color: roleColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Text(
          label!,
          style: AppTextStyles.forLocale(
            context,
            color: roleColor,
            size: 11,
            weight: FontWeight.w600,
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Color _roleColor(String r) {
    switch (r.toLowerCase()) {
      case 'super_admin':
        return AppColors.error;
      case 'school_admin':
        return AppColors.primary;
      case 'teacher':
        return AppColors.secondary;
      case 'student':
        return AppColors.success;
      case 'parent':
        return AppColors.warning;
      case 'staff':
        return AppColors.outlineDark;
      default:
        return AppColors.primary;
    }
  }
}
