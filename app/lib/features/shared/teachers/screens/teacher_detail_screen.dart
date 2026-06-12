import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_document_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_profile_model.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/timetable/widgets/weekly_timetable_grid.dart';
import 'package:intl/intl.dart';

class TeacherDetailScreen extends StatefulWidget {
  const TeacherDetailScreen({super.key, required this.teacherId});
  final String teacherId;

  @override
  State<TeacherDetailScreen> createState() => _TeacherDetailScreenState();
}

class _TeacherDetailScreenState extends State<TeacherDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  String _academicYear = '';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<TeacherProvider>();
      await prov.loadTeacherById(widget.teacherId);
      await prov.loadPerformance(widget.teacherId,
          academicYear: _academicYear.isEmpty ? null : _academicYear);
      await prov.loadSchedule(widget.teacherId,
          academicYear: _academicYear.isEmpty ? null : _academicYear);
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

    if (prov.state == TeacherUiState.loading && teacher == null) {
      return const Scaffold(
        body: ProfSkeletonLoader(variant: ProfSkeletonVariant.profile),
      );
    }

    if (prov.state == TeacherUiState.error && teacher == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                (prov.errorKey ?? 'app.error.generic').tr(),
                style: AppTextStyles.forLocale(context,
                    color: AppColors.error, size: 15, weight: FontWeight.w600),
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton(
                onPressed: () => prov.loadTeacherById(widget.teacherId),
                child: Text('app.retry'.tr()),
              ),
            ],
          ),
        ),
      );
    }

    if (teacher == null) {
      return const Scaffold(body: SizedBox.shrink());
    }

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          _TeacherHeroHeader(teacher: teacher),
          SliverPersistentHeader(
            pinned: true,
            delegate: _TabBarDelegate(
              TabBar(
                controller: _tabs,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelColor: AppColors.primary,
                unselectedLabelColor:
                    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5),
                indicatorColor: AppColors.primary,
                tabs: [
                  Tab(text: 'teachers.tabs.profile'.tr()),
                  Tab(text: 'teachers.tabs.classes'.tr()),
                  Tab(text: 'teachers.tabs.stats'.tr()),
                  Tab(text: 'teachers.tabs.documents'.tr()),
                ],
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabs,
          children: [
            _ProfileTab(teacher: teacher),
            _ClassesTab(
              teacherId: widget.teacherId,
              academicYear: _academicYear,
              onYearChanged: (y) {
                setState(() => _academicYear = y);
                final p = context.read<TeacherProvider>();
                p.loadAssignments(widget.teacherId,
                    academicYear: y.isEmpty ? null : y);
                p.loadSchedule(widget.teacherId,
                    academicYear: y.isEmpty ? null : y);
              },
            ),
            _StatsTab(teacherId: widget.teacherId),
            _DocumentsTab(teacherId: widget.teacherId),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () =>
            context.push('/school-admin/teachers/${widget.teacherId}/edit'),
        child: const Icon(Icons.edit_outlined),
      ),
    );
  }
}

// ── Hero header ───────────────────────────────────────────────────────────────

class _TeacherHeroHeader extends StatelessWidget {
  const _TeacherHeroHeader({required this.teacher});
  final TeacherProfileModel teacher;

  @override
  Widget build(BuildContext context) {
    final initials = teacher.fullName.isNotEmpty
        ? teacher.fullName
            .split(' ')
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase()
        : '?';

    return SliverAppBar(
      expandedHeight: 220,
      pinned: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.more_vert),
          onPressed: () => _showOptions(context),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(
          fit: StackFit.expand,
          children: [
            teacher.photoUrl != null
                ? Image.network(teacher.photoUrl!, fit: BoxFit.cover)
                : Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [AppColors.primary, AppColors.secondary],
                      ),
                    ),
                  ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
            Positioned(
              bottom: AppSpacing.md,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Row(
                children: [
                  ProfAvatar(
                    imageUrl: teacher.photoUrl,
                    initials: initials,
                    size: ProfAvatarSize.xlarge,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teacher.fullName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          teacher.employeeId,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                          ),
                        ),
                        if (teacher.specialization != null)
                          Text(
                            teacher.specialization!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13,
                            ),
                          ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            if (teacher.phone != null)
                              _ContactIcon(
                                icon: Icons.phone_outlined,
                                onTap: () =>
                                    launchUrl(Uri.parse('tel:${teacher.phone}')),
                              ),
                            if (teacher.email.isNotEmpty)
                              _ContactIcon(
                                icon: Icons.email_outlined,
                                onTap: () => launchUrl(
                                    Uri.parse('mailto:${teacher.email}')),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('app.edit'.tr()),
              onTap: () {
                Navigator.pop(context);
                context.push('/school-admin/teachers/${teacher.id}/edit');
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment_outlined),
              title: Text('teachers.assignments.manage'.tr()),
              onTap: () {
                Navigator.pop(context);
                context.push(
                    '/school-admin/teachers/${teacher.id}/assignments');
              },
            ),
            ListTile(
              leading: Icon(Icons.delete_outline, color: AppColors.error),
              title: Text('app.delete'.tr(),
                  style: TextStyle(color: AppColors.error)),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    ProfDialog.show(
      context,
      variant: ProfDialogVariant.warning,
      title: 'teachers.delete.confirm.title'.tr(),
      message: 'teachers.delete.confirm.message'.tr(),
      confirmLabel: 'app.delete'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        Navigator.of(context).pop();
        await context.read<TeacherProvider>().deleteTeacher(teacher.id);
        if (context.mounted) {
          ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'teachers.delete.success'.tr());
          context.pop();
        }
      },
    );
  }
}

class _ContactIcon extends StatelessWidget {
  const _ContactIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: AppSpacing.xs),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Icon(icon, color: Colors.white, size: 16),
      ),
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  const _TabBarDelegate(this.tabBar);
  final TabBar tabBar;

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate old) => old.tabBar != tabBar;
}

// ── Profile tab ───────────────────────────────────────────────────────────────

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.teacher});
  final TeacherProfileModel teacher;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        ProfCard(
          variant: ProfCardVariant.bordered,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(context, 'teachers.tabs.profile'.tr(),
                  Icons.person_outline),
              const SizedBox(height: AppSpacing.sm),
              _infoRow(context, Icons.email_outlined, teacher.email),
              if (teacher.phone != null)
                _infoRow(context, Icons.phone_outlined, teacher.phone!),
              if (teacher.address != null)
                _infoRow(context, Icons.location_on_outlined, teacher.address!),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ProfCard(
          variant: ProfCardVariant.bordered,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(context, 'teachers.form.professional_section'.tr(),
                  Icons.work_outline),
              const SizedBox(height: AppSpacing.sm),
              if (teacher.specialization != null)
                _infoRow(context, Icons.school_outlined,
                    teacher.specialization!),
              if (teacher.qualifications != null)
                _infoRow(context, Icons.badge_outlined,
                    teacher.qualifications!),
              _infoRow(
                context,
                Icons.timeline_outlined,
                '${'teachers.experience'.tr()}: ${teacher.yearsExperience} ans',
              ),
              _infoRow(
                context,
                Icons.article_outlined,
                'teachers.contract_type'.tr() +
                    ': ' +
                    _contractLabel(teacher.contractType),
              ),
              if (teacher.joinDate != null)
                _infoRow(
                  context,
                  Icons.calendar_today_outlined,
                  '${'teachers.join_date'.tr()}: ${DateFormat.yMMMd().format(teacher.joinDate!)}',
                ),
            ],
          ),
        ),
        if (teacher.bio != null && teacher.bio!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ProfCard(
            variant: ProfCardVariant.bordered,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                    context, 'teachers.bio'.tr(), Icons.format_quote_outlined),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  teacher.bio!,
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
              ],
            ),
          ),
        ],
      ],
    );
  }

  String _contractLabel(String type) {
    return switch (type) {
      'part_time' => 'teachers.contract.part_time'.tr(),
      'contract' => 'teachers.contract.contract'.tr(),
      _ => 'teachers.contract.permanent'.tr(),
    };
  }

  Widget _sectionTitle(BuildContext context, String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: AppSpacing.xs),
        Text(
          title,
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 15,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
}

// ── Classes tab ───────────────────────────────────────────────────────────────

class _ClassesTab extends StatelessWidget {
  const _ClassesTab({
    required this.teacherId,
    required this.academicYear,
    required this.onYearChanged,
  });
  final String teacherId;
  final String academicYear;
  final void Function(String) onYearChanged;

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();
    final assignments = prov.detailAssignments;
    final schedule = prov.schedule;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        _AcademicYearSelector(
          value: academicYear,
          onChanged: onYearChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        if (assignments.isEmpty)
          Center(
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
          )
        else
          ...assignments.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ProfCard(
                  variant: ProfCardVariant.bordered,
                  child: Row(
                    children: [
                      _SubjectChip(
                          name: a.subjectName, colorHex: a.subjectColor),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.className,
                              style: AppTextStyles.forLocale(
                                context,
                                color:
                                    Theme.of(context).colorScheme.onSurface,
                                size: 15,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${a.studentsCount} élèves',
                              style: AppTextStyles.forLocale(
                                context,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.6),
                                size: 12,
                                weight: FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        const SizedBox(height: AppSpacing.md),
        if (schedule.isNotEmpty) ...[
          Text(
            'teachers.portal.my_schedule'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 340,
            child: WeeklyTimetableGrid(
              slots: schedule,
              weekOffset: 0,
              todayColumnIndex: DateTime.now().weekday,
              onSlotTap: (_) {},
              studentParentView: false,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton.icon(
          onPressed: () => context
              .push('/school-admin/teachers/$teacherId/assignments'),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text('teachers.assignments.manage'.tr()),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
      ],
    );
  }
}

class _AcademicYearSelector extends StatelessWidget {
  const _AcademicYearSelector({
    required this.value,
    required this.onChanged,
  });
  final String value;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final years = List.generate(3, (i) {
      final y = now.year - i;
      return '$y-${y + 1}';
    });
    return DropdownButtonFormField<String>(
      value: value.isEmpty ? years.first : value,
      decoration: InputDecoration(
        labelText: 'students.form.academic_year'.tr(),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.small)),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      ),
      items: years
          .map((y) => DropdownMenuItem(value: y, child: Text(y)))
          .toList(),
      onChanged: (v) => onChanged(v ?? ''),
    );
  }
}

class _SubjectChip extends StatelessWidget {
  const _SubjectChip({required this.name, required this.colorHex});
  final String name;
  final String colorHex;

  @override
  Widget build(BuildContext context) {
    final color = _hexColor(colorHex);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        name,
        style: AppTextStyles.forLocale(
          context,
          color: color,
          size: 12,
          weight: FontWeight.w700,
        ),
      ),
    );
  }

  Color _hexColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }
}

// ── Stats tab ─────────────────────────────────────────────────────────────────

class _StatsTab extends StatelessWidget {
  const _StatsTab({required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();
    final perf = prov.performance;

    if (perf == null) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.primary));
    }

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        // Rating overview
        ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    perf.avgRating.toStringAsFixed(1),
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.warning,
                      size: 40,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(5, (i) {
                          return Icon(
                            i < perf.avgRating.floor()
                                ? Icons.star
                                : Icons.star_border,
                            color: AppColors.warning,
                            size: 20,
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
                          size: 12,
                          weight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        // KPI cards
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                icon: Icons.groups_outlined,
                label: 'teachers.performance.students_count'.tr(),
                value: '${perf.studentsCount}',
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _KpiCard(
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
              child: _KpiCard(
                icon: Icons.event_available_outlined,
                label: 'teachers.performance.attendance_rate'.tr(),
                value: '${perf.attendanceRate.toStringAsFixed(1)}%',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _KpiCard(
                icon: Icons.check_circle_outline,
                label: 'teachers.performance.exam_completion'.tr(),
                value: '${perf.examCompletionRate.toStringAsFixed(1)}%',
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        if (perf.monthlyAttendance.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          ProfCard(
            variant: ProfCardVariant.bordered,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'teachers.performance.attendance_rate'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SizedBox(
                  height: 160,
                  child: BarChart(
                    BarChartData(
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final idx = v.toInt();
                              if (idx < 0 ||
                                  idx >= perf.monthlyAttendance.length) {
                                return const SizedBox.shrink();
                              }
                              return Text(
                                perf.monthlyAttendance[idx].month,
                                style: const TextStyle(fontSize: 10),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: perf.monthlyAttendance
                          .asMap()
                          .entries
                          .map((e) => BarChartGroupData(
                                x: e.key,
                                barRods: [
                                  BarChartRodData(
                                    toY: e.value.rate,
                                    color: AppColors.primary
                                        .withValues(alpha: 0.85),
                                    width: 16,
                                    borderRadius:
                                        BorderRadius.circular(4),
                                  ),
                                ],
                              ))
                          .toList(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (perf.ratingComments.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            'teachers.performance.rating'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 15,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...perf.ratingComments.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: ProfCard(
                  variant: ProfCardVariant.bordered,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            c.studentName,
                            style: AppTextStyles.forLocale(
                              context,
                              color:
                                  Theme.of(context).colorScheme.onSurface,
                              size: 13,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          ...List.generate(
                            5,
                            (i) => Icon(
                              i < c.rating
                                  ? Icons.star
                                  : Icons.star_border,
                              size: 14,
                              color: AppColors.warning,
                            ),
                          ),
                        ],
                      ),
                      if (c.comment != null && c.comment!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          c.comment!,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.75),
                            size: 13,
                            weight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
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
              size: 24,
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

// ── Documents tab ─────────────────────────────────────────────────────────────

class _DocumentsTab extends StatelessWidget {
  const _DocumentsTab({required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<TeacherProvider>();
    final docs = prov.detailDocuments;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        mini: true,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _uploadDocumentDialog(context),
        child: const Icon(Icons.upload_file),
      ),
      body: docs.isEmpty
          ? Center(
              child: Text(
                'teachers.documents.empty'.tr(),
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
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: docs.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) => _DocTile(
                doc: docs[i],
                teacherId: teacherId,
              ),
            ),
    );
  }

  void _uploadDocumentDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'teachers.documents.upload'.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            ...['cv', 'diploma', 'contract', 'id', 'other']
                .map((type) => ListTile(
                      leading: Icon(_docIcon(type)),
                      title: Text('teachers.documents.$type'.tr()),
                      onTap: () {
                        Navigator.pop(context);
                        ProfSnackbar.show(
                            context,
                            variant: ProfSnackbarVariant.info,
                            message: 'teachers.documents.upload'.tr());
                      },
                    )),
          ],
        ),
      ),
    );
  }

  IconData _docIcon(String type) => switch (type) {
        'cv' => Icons.description_outlined,
        'diploma' => Icons.school_outlined,
        'contract' => Icons.article_outlined,
        'id' => Icons.badge_outlined,
        _ => Icons.insert_drive_file_outlined,
      };
}

class _DocTile extends StatelessWidget {
  const _DocTile({required this.doc, required this.teacherId});
  final TeacherDocumentModel doc;
  final String teacherId;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Row(
        children: [
          Icon(_docIcon(doc.documentType), color: AppColors.primary, size: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.fileName,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w600,
                  ),
                ),
                Text(
                  'teachers.documents.${doc.documentType}'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6),
                    size: 12,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            onPressed: () => launchUrl(Uri.parse(doc.fileUrl)),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: AppColors.error),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    ProfDialog.show(
      context,
      variant: ProfDialogVariant.warning,
      title: 'app.delete'.tr(),
      message: doc.fileName,
      confirmLabel: 'app.delete'.tr(),
      cancelLabel: 'app.cancel'.tr(),
      onConfirm: () async {
        Navigator.of(context).pop();
        await context
            .read<TeacherProvider>()
            .deleteDocument(teacherId, doc.id);
        if (context.mounted) {
          ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'app.done'.tr());
        }
      },
    );
  }

  IconData _docIcon(String type) => switch (type) {
        'cv' => Icons.description_outlined,
        'diploma' => Icons.school_outlined,
        'contract' => Icons.article_outlined,
        'id' => Icons.badge_outlined,
        _ => Icons.insert_drive_file_outlined,
      };
}
