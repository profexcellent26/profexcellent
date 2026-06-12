import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/exams/widgets/exam_countdown_widget.dart';

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      if (auth == null) return;
      final ep = context.read<ExamProvider>();
      final ap = context.read<AttendanceProvider>();
      if (auth.schoolId != null) {
        await ep.loadUpcomingExams(auth.schoolId!);
      }
      await ap.loadStudentStatistics(auth.id);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<ExamProvider>();
    final ap = context.watch<AttendanceProvider>();
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/student/timetable'),
          child: ListTile(
            leading: const Icon(Icons.calendar_month_outlined,
                color: AppColors.primary),
            title: Text(
              'dashboard_cards.student_timetable'.tr(),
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
          onTap: () => context.push('/student/attendance'),
          child: ListTile(
            leading:
                const Icon(Icons.event_available_outlined, color: AppColors.secondary),
            title: Text(
              'dashboard_cards.student_attendance_month'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              ap.studentStats == null
                  ? 'app.loading'.tr()
                  : '${ap.studentStats!.presentPct.toStringAsFixed(0)}%',
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.65),
                size: 14,
                weight: FontWeight.w500,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/student/grades'),
          child: ListTile(
            leading: const Icon(Icons.bar_chart, color: AppColors.primary),
            title: Text(
              'dashboard_cards.student_grades'.tr(),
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
        if (ep.upcoming.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ExamCountdownWidget(exam: ep.upcoming.first),
        ],
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/student/library'),
          child: ListTile(
            leading: const Icon(Icons.local_library_outlined,
                color: AppColors.secondary),
            title: Text(
              'library.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              'library.history.current'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }
}
