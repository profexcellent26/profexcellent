import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_badge.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/exams/widgets/exam_countdown_widget.dart';

class ParentHomePage extends StatefulWidget {
  const ParentHomePage({super.key});

  @override
  State<ParentHomePage> createState() => _ParentHomePageState();
}

class _ParentHomePageState extends State<ParentHomePage> {
  String? _cachedStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      final childId = auth?.linkedStudentId;
      if (childId == null || childId.isEmpty) return;
      final ep = context.read<ExamProvider>();
      final ap = context.read<AttendanceProvider>();
      if (auth?.schoolId != null) {
        await ep.loadUpcomingExams(auth!.schoolId!);
      }
      final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final st = await ap.cachedTodayStatus(childId, today);
      if (mounted) {
        setState(() => _cachedStatus = st);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>().user;
    final childId = auth?.linkedStudentId;
    final ep = context.watch<ExamProvider>();
    final scheme = Theme.of(context).colorScheme;

    if (childId == null || childId.isEmpty) {
      return ProfEmptyState(
        icon: Icons.family_restroom_outlined,
        title: 'app.empty.title'.tr(),
        subtitle: 'app.empty.subtitle'.tr(),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/parent/timetable'),
          child: ListTile(
            leading: const Icon(Icons.calendar_month_outlined,
                color: AppColors.primary),
            title: Text(
              'dashboard_cards.parent_timetable'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          child: ListTile(
            leading: const Icon(Icons.today_outlined, color: AppColors.secondary),
            title: Text(
              'dashboard_cards.parent_today_status'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              _cachedStatus != null
                  ? 'attendance.status.${_cachedStatus!}'.tr()
                  : 'app.loading'.tr(),
            ),
            trailing: ProfBadge.status(
              label: _cachedStatus ?? '—',
              statusType: _cachedStatus == 'absent'
                  ? ProfStatusBadgeType.inactive
                  : ProfStatusBadgeType.active,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/parent/attendance'),
          child: ListTile(
            title: Text('dashboard_cards.parent_calendar'.tr()),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/parent/grades'),
          child: ListTile(
            leading: const Icon(Icons.bar_chart, color: AppColors.primary),
            title: Text('dashboard_cards.parent_grades'.tr()),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        if (ep.upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ExamCountdownWidget(exam: ep.upcoming.first),
        ],
        const SizedBox(height: AppSpacing.md),
        // SmartClass shortcut
        ProfCard(
          variant: ProfCardVariant.gradient,
          onTap: () => context.push('/parent/child-progress'),
          child: ListTile(
            leading: const Icon(Icons.insights_outlined, color: Colors.white),
            title: Text(
              'Suivi de progression',
              style: AppTextStyles.forLocale(
                context,
                color: Colors.white,
                size: 15,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: const Text(
              'Notes, présences et infos de classe',
              style: TextStyle(color: Colors.white70, fontSize: 12),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.white),
          ),
        ),
      ],
    );
  }
}
