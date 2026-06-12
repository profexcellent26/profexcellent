import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// "My Learning Journey" — visible to the student role.
/// Route: /student/progress
class StudentProgressScreen extends StatefulWidget {
  const StudentProgressScreen({super.key});

  @override
  State<StudentProgressScreen> createState() => _StudentProgressScreenState();
}

class _StudentProgressScreenState extends State<StudentProgressScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      final ep = context.read<ExamProvider>();
      final ap = context.read<AttendanceProvider>();
      final cp = context.read<ClassroomProvider>();

      final now = DateTime.now();
      await Future.wait([
        ep.loadStudentGradebook(auth?.id ?? ''),
        ap.loadReport(
          month: now.month,
          year: now.year,
          schoolId: auth?.schoolId,
        ),
        cp.loadLessons(),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>().user;
    final ep = context.watch<ExamProvider>();
    final ap = context.watch<AttendanceProvider>();
    final cp = context.watch<ClassroomProvider>();
    final sp = context.watch<StudentProvider>();

    final isLoading = ep.state == ExamUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text('student.progress_title'.tr()),
      ),
      body: isLoading
          ? const ProfSkeletonLoader(itemCount: 6)
          : RefreshIndicator(
              onRefresh: () async {
                await ep.loadStudentGradebook(auth?.id ?? '');
              },
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  // ── Profile summary ────────────────────────────────────
                  _ProfileHeader(
                    name: auth?.name ?? '—',
                    className: sp.classes.isNotEmpty
                        ? sp.classes.first.name
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Stats row ──────────────────────────────────────────
                  _StatsRow(
                    average: ep.studentGradebook?.overallAverage,
                    attendanceRate: _attendanceRate(ap.report),
                    lessonsCount: cp.lessons.length,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // ── Grades by subject ──────────────────────────────────
                  _SectionHeader(
                      label: 'student.grades_by_subject'.tr()),
                  const SizedBox(height: AppSpacing.xs),
                  if (ep.studentGradebook?.subjects.isEmpty ?? true)
                    const ProfEmptyState(
                      icon: Icons.grade_outlined,
                      title: 'Aucune note',
                      subtitle: 'Vos résultats apparaîtront ici.',
                    )
                  else
                    _GradesChart(
                        subjects: ep.studentGradebook!.subjects),
                  const SizedBox(height: AppSpacing.md),

                  // ── Recent grades list ─────────────────────────────────
                  _SectionHeader(label: 'student.recent_grades'.tr()),
                  const SizedBox(height: AppSpacing.xs),
                  ...((ep.studentGradebook?.subjects ?? []).map(
                    (s) => _SubjectGradeRow(
                      subject: s.subjectName,
                      average: s.average,
                    ),
                  )),
                  const SizedBox(height: AppSpacing.md),

                  // ── Lessons / materials ────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _SectionHeader(
                          label: 'student.lesson_materials'.tr()),
                      TextButton(
                        onPressed: () =>
                            context.push('/student/classroom'),
                        child: const Text('Voir tout'),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  if (cp.lessons.isEmpty)
                    const ProfEmptyState(
                      icon: Icons.book_outlined,
                      title: 'Aucune leçon',
                      subtitle: 'Les leçons de vos cours apparaîtront ici.',
                    )
                  else
                    ...cp.lessons.take(3).map((l) => Padding(
                          padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm),
                          child: ProfCard(
                            variant: ProfCardVariant.bordered,
                            onTap: () => context.push(
                                '/student/classroom-viewer/${l.id}'),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.book_outlined,
                                  color: AppColors.primary),
                              title: Text(l.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                              subtitle: l.subjectName != null
                                  ? Text(l.subjectName!)
                                  : null,
                              trailing: const Icon(
                                  Icons.chevron_right),
                            ),
                          ),
                        )),
                ],
              ),
            ),
    );
  }

  double _attendanceRate(Map<String, dynamic> report) {
    try {
      final rate = report['overall']?['attendance_rate'];
      return (rate as num?)?.toDouble() ?? 0.0;
    } catch (_) {
      return 0.0;
    }
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, this.className});
  final String name;
  final String? className;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.gradient,
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white24,
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : '?',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                if (className != null)
                  Text(className!,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.average,
    required this.attendanceRate,
    required this.lessonsCount,
  });
  final double? average;
  final double attendanceRate;
  final int lessonsCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatTile(
            label: 'Moyenne',
            value: average != null
                ? average!.toStringAsFixed(1)
                : '—',
            icon: Icons.grade_outlined,
            color: AppColors.primary),
        const SizedBox(width: AppSpacing.sm),
        _StatTile(
            label: 'Présences',
            value: '${attendanceRate.toInt()}%',
            icon: Icons.check_circle_outline,
            color: AppColors.success),
        const SizedBox(width: AppSpacing.sm),
        _StatTile(
            label: 'Leçons',
            value: '$lessonsCount',
            icon: Icons.book_outlined,
            color: AppColors.secondary),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: ProfCard(
        variant: ProfCardVariant.bordered,
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.6))),
          ],
        ),
      ),
    );
  }
}

class _GradesChart extends StatelessWidget {
  const _GradesChart({required this.subjects});
  final List subjects;

  @override
  Widget build(BuildContext context) {
    if (subjects.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          barTouchData: BarTouchData(enabled: false),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (v, _) {
                  final i = v.toInt();
                  if (i >= subjects.length) {
                    return const SizedBox.shrink();
                  }
                  final name = (subjects[i].subjectName as String)
                      .split(' ')
                      .first;
                  return Text(name,
                      style: const TextStyle(fontSize: 9));
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          maxY: 20,
          barGroups: subjects.asMap().entries.map((e) {
            final avg = (e.value.average as double?) ?? 0;
            return BarChartGroupData(
              x: e.key,
              barRods: [
                BarChartRodData(
                  toY: avg,
                  color: avg >= 10
                      ? AppColors.primary
                      : AppColors.error,
                  width: 18,
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4)),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _SubjectGradeRow extends StatelessWidget {
  const _SubjectGradeRow(
      {required this.subject, required this.average});
  final String subject;
  final double? average;

  @override
  Widget build(BuildContext context) {
    final color = (average ?? 0) >= 10
        ? AppColors.success
        : AppColors.error;
    return Padding(
      padding:
          const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(child: Text(subject)),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Text(
              average?.toStringAsFixed(1) ?? '—',
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 15,
          weight: FontWeight.w700,
        ));
  }
}
