import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';

/// Reusable blocks for role dashboards.
class AttendanceDashboardWidget extends StatefulWidget {
  const AttendanceDashboardWidget({
    super.key,
    required this.variant,
  });

  /// teacher | admin | student
  final String variant;

  @override
  State<AttendanceDashboardWidget> createState() =>
      _AttendanceDashboardWidgetState();
}

class _AttendanceDashboardWidgetState extends State<AttendanceDashboardWidget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      final ap = context.read<AttendanceProvider>();
      if (widget.variant == 'admin' && auth?.schoolId != null) {
        await ap.loadClassStatistics(schoolId: auth!.schoolId);
        await ap.loadAtRiskStudents(auth.schoolId);
      }
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final ap = context.watch<AttendanceProvider>();
    final scheme = Theme.of(context).colorScheme;

    if (widget.variant == 'teacher') {
      return ProfCard(
        variant: ProfCardVariant.elevated,
        onTap: () => context.push('/teacher/attendance'),
        child: ListTile(
          leading: const Icon(Icons.how_to_reg_outlined, color: AppColors.primary),
          title: Text(
            'dashboard_cards.teacher_today_call'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            'attendance.mark'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface.withValues(alpha: 0.65),
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
    }

    if (widget.variant == 'admin') {
      final avg = ap.classSummaries.isEmpty
          ? 0.0
          : ap.classSummaries
                  .map((c) => c.ratePct)
                  .reduce((a, b) => a + b) /
              ap.classSummaries.length;
      return ProfCard(
        variant: ProfCardVariant.elevated,
        onTap: () => context.push('/school-admin/attendance/report'),
        child: ListTile(
          leading:
              const Icon(Icons.percent_outlined, color: AppColors.secondary),
          title: Text(
            'dashboard_cards.admin_attendance'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            '${avg.toStringAsFixed(0)}% · ${'attendance.at_risk.title'.tr()}: ${ap.atRisk.length}',
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface.withValues(alpha: 0.65),
              size: 13,
              weight: FontWeight.w400,
            ),
          ),
          trailing: const Icon(Icons.chevron_right),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
