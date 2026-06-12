import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/timetable/widgets/weekly_timetable_grid.dart';

class TeacherPortalScreen extends StatefulWidget {
  const TeacherPortalScreen({super.key});

  @override
  State<TeacherPortalScreen> createState() => _TeacherPortalScreenState();
}

class _TeacherPortalScreenState extends State<TeacherPortalScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      if (auth == null) return;

      final teacherProv = context.read<TeacherProvider>();
      final studentProv = context.read<StudentProvider>();

      await teacherProv.loadTeacherById(auth.id);
      await teacherProv.loadAssignments(auth.id);
      await teacherProv.loadSchedule(auth.id);
      await teacherProv.loadPerformance(auth.id);
      await studentProv.loadStudents();
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();
    final teacher = prov.detail;

    return Scaffold(
      appBar: AppBar(
        title: Text('teachers.portal.title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: AppColors.primary,
          unselectedLabelColor:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'teachers.tabs.profile'.tr()),
            Tab(text: 'teachers.portal.my_classes'.tr()),
            Tab(text: 'teachers.portal.my_schedule'.tr()),
            Tab(text: 'teachers.portal.my_students'.tr()),
            Tab(text: 'teachers.portal.my_performance'.tr()),
          ],
        ),
      ),
      body: prov.state == TeacherUiState.loading && teacher == null
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.profile)
          : TabBarView(
              controller: _tabs,
              children: [
                _PortalProfileTab(teacher: teacher),
                _PortalClassesTab(),
                _PortalScheduleTab(),
                _PortalStudentsTab(
                  search: _searchQuery,
                  onSearchChanged: (q) => setState(() => _searchQuery = q),
                ),
                _PortalStatsTab(),
              ],
            ),
    );
  }
}

// ── Profile tab ───────────────────────────────────────────────────────────────

class _PortalProfileTab extends StatelessWidget {
  const _PortalProfileTab({this.teacher});
  final dynamic teacher;

  @override
  Widget build(BuildContext context) {
    if (teacher == null) {
      return Center(
        child: Text(
          'app.empty.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 14,
            weight: FontWeight.w400,
          ),
        ),
      );
    }

    final initials = '${teacher.firstName[0]}${teacher.lastName.isNotEmpty ? teacher.lastName[0] : ''}'
        .toUpperCase();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Center(
          child: ProfAvatar(
            imageUrl: teacher.photoUrl,
            initials: initials,
            size: ProfAvatarSize.xlarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Center(
          child: Text(
            teacher.fullName,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 22,
              weight: FontWeight.w800,
            ),
          ),
        ),
        Center(
          child: Text(
            teacher.employeeId,
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.primary,
              size: 14,
              weight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.bordered,
          child: Column(
            children: [
              _row(context, Icons.email_outlined, teacher.email),
              if (teacher.phone != null)
                _row(context, Icons.phone_outlined, teacher.phone!),
              if (teacher.specialization != null)
                _row(context, Icons.school_outlined,
                    teacher.specialization!),
              _row(
                  context,
                  Icons.article_outlined,
                  'teachers.contract_type'.tr() +
                      ': ' +
                      _contractLabel(teacher.contractType)),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          onPressed: () => context.push('/teacher/portal/edit'),
          icon: const Icon(Icons.edit_outlined, size: 16),
          label: Text('app.edit'.tr()),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 44),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon,
              size: 16,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5)),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.8),
                size: 14,
                weight: FontWeight.w400,
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _contractLabel(String type) => switch (type) {
        'part_time' => 'teachers.contract.part_time'.tr(),
        'contract' => 'teachers.contract.contract'.tr(),
        _ => 'teachers.contract.permanent'.tr(),
      };
}

// ── Classes tab ───────────────────────────────────────────────────────────────

class _PortalClassesTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();
    final assignments = prov.detailAssignments;

    if (assignments.isEmpty) {
      return Center(
        child: Text(
          'teachers.assignments.empty'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.5),
            size: 14,
            weight: FontWeight.w400,
          ),
        ),
      );
    }

    // Group by class
    final classMap = <String, List<String>>{};
    final classStudentCount = <String, int>{};
    for (final a in assignments) {
      classMap.putIfAbsent(a.className, () => []).add(a.subjectName);
      classStudentCount[a.className] = a.studentsCount;
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: classMap.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final className = classMap.keys.elementAt(i);
        final subjects = classMap[className]!;
        final count = classStudentCount[className] ?? 0;
        return ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                className,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 17,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '$count élèves',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xxs,
                children: subjects
                    .map((s) => Chip(
                          label: Text(s,
                              style: const TextStyle(fontSize: 12)),
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.1),
                          labelStyle: TextStyle(color: AppColors.primary),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          padding: EdgeInsets.zero,
                        ))
                    .toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Schedule tab ──────────────────────────────────────────────────────────────

class _PortalScheduleTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final schedule = context.watch<TeacherProvider>().schedule;

    if (schedule.isEmpty) {
      return Center(
        child: Text(
          'timetable.no_class'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context)
                .colorScheme
                .onSurface
                .withValues(alpha: 0.5),
            size: 14,
            weight: FontWeight.w400,
          ),
        ),
      );
    }

    return WeeklyTimetableGrid(
      slots: schedule,
      weekOffset: 0,
      todayColumnIndex: DateTime.now().weekday,
      onSlotTap: (_) {},
      studentParentView: false,
    );
  }
}

// ── Students tab ──────────────────────────────────────────────────────────────

class _PortalStudentsTab extends StatelessWidget {
  const _PortalStudentsTab({
    required this.search,
    required this.onSearchChanged,
  });
  final String search;
  final void Function(String) onSearchChanged;

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final students = sp.students
        .where((s) =>
            search.isEmpty ||
            s.fullName.toLowerCase().contains(search.toLowerCase()))
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
          child: TextField(
            decoration: InputDecoration(
              hintText: 'students.search_placeholder'.tr(),
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.medium)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            ),
            onChanged: onSearchChanged,
          ),
        ),
        if (sp.state == StudentUiState.loading)
          const Expanded(
              child: ProfSkeletonLoader(
                  variant: ProfSkeletonVariant.listItem))
        else if (students.isEmpty)
          Expanded(
            child: Center(
              child: Text(
                'students.empty.title'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                  size: 14,
                  weight: FontWeight.w400,
                ),
              ),
            ),
          )
        else
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: students.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1),
              itemBuilder: (context, i) {
                final s = students[i];
                final initials = s.fullName
                    .split(' ')
                    .map((e) => e.isNotEmpty ? e[0] : '')
                    .take(2)
                    .join()
                    .toUpperCase();
                return ListTile(
                  leading: ProfAvatar(
                    imageUrl: s.photoUrl,
                    initials: initials,
                    size: ProfAvatarSize.small,
                  ),
                  title: Text(
                    s.fullName,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context).colorScheme.onSurface,
                      size: 14,
                      weight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(s.className ?? '—'),
                  onTap: () =>
                      context.push('/teacher/students/${s.id}'),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ── Stats tab ─────────────────────────────────────────────────────────────────

class _PortalStatsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final perf = context.watch<TeacherProvider>().performance;

    if (perf == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            children: [
              Text(
                perf.avgRating.toStringAsFixed(1),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.warning,
                  size: 48,
                  weight: FontWeight.w800,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  return Icon(
                    i < perf.avgRating.floor()
                        ? Icons.star
                        : Icons.star_border,
                    color: AppColors.warning,
                    size: 24,
                  );
                }),
              ),
              Text(
                '${perf.ratingCount} ${'teachers.performance.rating'.tr()}',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.6),
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.groups_outlined,
                label: 'teachers.performance.students_count'.tr(),
                value: '${perf.studentsCount}',
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.class_outlined,
                label: 'teachers.performance.classes_count'.tr(),
                value: '${perf.classesTaught}',
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                icon: Icons.event_available_outlined,
                label: 'teachers.performance.attendance_rate'.tr(),
                value: '${perf.attendanceRate.toStringAsFixed(1)}%',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _StatTile(
                icon: Icons.check_circle_outline,
                label: 'teachers.performance.exam_completion'.tr(),
                value: '${perf.examCompletionRate.toStringAsFixed(1)}%',
                color: AppColors.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.elevated,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTextStyles.forLocale(
              context,
              color: color,
              size: 22,
              weight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.65),
              size: 11,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
