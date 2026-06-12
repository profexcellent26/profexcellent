import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/attendance/widgets/attendance_dashboard_widget.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/hr/providers/hr_provider.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';
import 'package:profexcellent/features/shared/subscriptions/widgets/subscription_banner_widget.dart';

class SchoolAdminHomePage extends StatefulWidget {
  const SchoolAdminHomePage({super.key});

  @override
  State<SchoolAdminHomePage> createState() => _SchoolAdminHomePageState();
}

class _SchoolAdminHomePageState extends State<SchoolAdminHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      context.read<StudentProvider>().loadClasses();
      context.read<TeacherProvider>().loadTeachers();
      context.read<HrProvider>().loadStaff();
      context.read<HrProvider>().loadLeaveRequests(status: 'pending');
      final admProv = context.read<AdmissionsProvider>();
      await admProv.loadAcademicYears();
      if (mounted) {
        admProv.loadStatistics(academicYearId: admProv.currentYear?.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final tp = context.watch<TeacherProvider>();
    final hr = context.watch<HrProvider>();
    final adm = context.watch<AdmissionsProvider>();
    final firstClassId = sp.classes.isNotEmpty ? sp.classes.first.id : null;
    final teacherCount = tp.teachers.length;
    final pendingLeaves = hr.pendingLeaveRequests.length;
    final totalApps = adm.stats.totalApplications;
    final submittedApps =
        adm.applications.where((a) => a.status == 'submitted').length;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        const SubscriptionBannerWidget(),
        const SizedBox(height: AppSpacing.sm),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/analytics'),
          child: ListTile(
            leading: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF4F46E5).withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Text('✨', style: TextStyle(fontSize: 16)),
            ),
            title: Text(
              'analytics.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              'analytics.hero.subtitle'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
                size: 12,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        const AttendanceDashboardWidget(variant: 'admin'),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.go('/school-admin/timetable'),
          child: ListTile(
            leading: const Icon(Icons.calendar_month_outlined,
                color: AppColors.secondary),
            title: Text(
              'nav.timetable'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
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
          onTap: () => context.go('/school-admin/exams'),
          child: ListTile(
            leading: const Icon(Icons.edit_note, color: AppColors.primary),
            title: Text(
              'exams.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        if (firstClassId != null) ...[
          const SizedBox(height: AppSpacing.md),
          ProfCard(
            variant: ProfCardVariant.elevated,
            onTap: () => context.go('/school-admin/gradebook/$firstClassId'),
            child: ListTile(
              leading: const Icon(Icons.bar_chart, color: AppColors.secondary),
              title: Text(
                'dashboard_cards.admin_pass_rates'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w700,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.go('/school-admin/students'),
          child: ListTile(
            leading:
                const Icon(Icons.groups_2_outlined, color: AppColors.primary),
            title: Text(
              'students.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              'students.search_placeholder'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.go('/school-admin/teachers'),
          child: ListTile(
            leading: const Icon(Icons.person_pin_outlined,
                color: AppColors.secondary),
            title: Text(
              'teachers.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              teacherCount > 0
                  ? '$teacherCount ${'roles.teacher'.tr()}'
                  : 'teachers.empty.subtitle'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/hr/leaves'),
          child: ListTile(
            leading: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.event_busy_outlined, color: AppColors.primary),
                if (pendingLeaves > 0)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$pendingLeaves',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              'hr.leave.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              pendingLeaves > 0
                  ? '$pendingLeaves ${'hr.leave.status.pending'.tr()}'
                  : 'hr.leave.empty.subtitle'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: pendingLeaves > 0
                    ? AppColors.error
                    : Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.65),
                size: 13,
                weight: pendingLeaves > 0 ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/hr/payroll'),
          child: ListTile(
            leading:
                const Icon(Icons.payments_outlined, color: AppColors.secondary),
            title: Text(
              'hr.payroll.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              'hr.payroll.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/announcements'),
          child: ListTile(
            leading: const Icon(Icons.campaign_outlined, color: Colors.amber),
            title: Text(
              'announcements.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            trailing: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              ),
              icon: const Icon(Icons.add, size: 16),
              label: Text('announcements.create'.tr(),
                  style: const TextStyle(fontSize: 11)),
              onPressed: () => context.push('/announcements/new'),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/library'),
          child: ListTile(
            leading: const Icon(Icons.local_library_outlined,
                color: AppColors.secondary),
            title: Text(
              'library.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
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
          onTap: () => context.push('/school-admin/admissions'),
          child: ListTile(
            leading: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.assignment_ind_outlined,
                    color: AppColors.primary),
                if (submittedApps > 0)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '$submittedApps',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            title: Text(
              'admissions.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              totalApps > 0
                  ? '$totalApps ${'admissions.stats.total'.tr()}'
                  : 'admissions.open'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.65),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _InventoryDashboardCards(),
      ],
    );
  }
}

class _InventoryDashboardCards extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/inventory/stock'),
          child: ListTile(
            leading: const Icon(Icons.inventory_2_outlined, color: Colors.teal),
            title: Text(
              'inventory.tabs.stock'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text('stock.low_stock_alert'.tr(),
                style: AppTextStyles.forLocale(context,
                    color: AppColors.error, size: 12, weight: FontWeight.w400)),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.elevated,
          onTap: () => context.push('/school-admin/inventory/maintenance'),
          child: ListTile(
            leading: const Icon(Icons.build_outlined, color: Colors.orange),
            title: Text(
              'maintenance.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 16,
                weight: FontWeight.w700,
              ),
            ),
            subtitle: Text('maintenance.status.pending'.tr(),
                style: AppTextStyles.forLocale(context,
                    color: AppColors.warning,
                    size: 12,
                    weight: FontWeight.w400)),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    );
  }
}
