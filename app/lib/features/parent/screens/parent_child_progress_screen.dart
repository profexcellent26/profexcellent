import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/attendance/providers/attendance_provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Read-only view for parents: grades, attendance, class info, teacher notes.
/// Route: /parent/child-progress
class ParentChildProgressScreen extends StatefulWidget {
  const ParentChildProgressScreen({super.key});

  @override
  State<ParentChildProgressScreen> createState() =>
      _ParentChildProgressScreenState();
}

class _ParentChildProgressScreenState
    extends State<ParentChildProgressScreen> {
  StudentModel? _selectedChild;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      // Load children linked to this parent
      await sp.loadStudents(
        status: 'active',
      );
      if (sp.students.isNotEmpty && mounted) {
        setState(() => _selectedChild = sp.students.first);
        await _loadChildData(sp.students.first);
      }
    });
  }

  Future<void> _loadChildData(StudentModel child) async {
    final auth = context.read<AuthProvider>().user;
    final now = DateTime.now();
    await Future.wait([
      context.read<ExamProvider>().loadStudentGradebook(child.id),
      context.read<AttendanceProvider>().loadReport(
            month: now.month,
            year: now.year,
            schoolId: auth?.schoolId,
            classId: child.classId,
          ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final sp = context.watch<StudentProvider>();
    final ep = context.watch<ExamProvider>();
    final ap = context.watch<AttendanceProvider>();

    final isLoading = sp.state == StudentUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: Text('parent.child_progress'.tr()),
      ),
      body: isLoading
          ? const ProfSkeletonLoader(itemCount: 5)
          : sp.students.isEmpty
              ? const ProfEmptyState(
                  icon: Icons.child_care_outlined,
                  title: 'Aucun enfant trouvé',
                  subtitle:
                      'Votre compte parent n\'a pas encore d\'enfant associé.',
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    // ── Child selector ─────────────────────────────────
                    if (sp.students.length > 1) ...[
                      DropdownButtonFormField<StudentModel>(
                        value: _selectedChild,
                        decoration: const InputDecoration(
                          labelText: 'Sélectionner un enfant',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.child_care_outlined),
                        ),
                        items: sp.students
                            .map((s) => DropdownMenuItem(
                                  value: s,
                                  child: Text(s.fullName),
                                ))
                            .toList(),
                        onChanged: (s) async {
                          if (s == null) return;
                          setState(() => _selectedChild = s);
                          await _loadChildData(s);
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    // ── Child info card ────────────────────────────────
                    if (_selectedChild != null) ...[
                      _ChildInfoCard(child: _selectedChild!),
                      const SizedBox(height: AppSpacing.md),
                      // ── Academic summary ───────────────────────────
                      _SectionLabel('Résultats académiques'),
                      const SizedBox(height: AppSpacing.xs),
                      ep.state == ExamUiState.loading
                          ? const ProfSkeletonLoader(itemCount: 3)
                          : ep.studentGradebook == null
                              ? const ProfEmptyState(
                                  icon: Icons.grade_outlined,
                                  title: 'Aucune note disponible',
                                  subtitle: 'Les résultats apparaîtront ici.',
                                )
                              : Column(
                                  children: [
                                    // Overall average
                                    _OverallAvgCard(
                                        avg: ep.studentGradebook!
                                            .overallAverage),
                                    const SizedBox(height: AppSpacing.sm),
                                    // Subject breakdown
                                    ...ep.studentGradebook!.subjects.map(
                                      (s) => _SubjectRow(
                                        name: s.subjectName,
                                        avg: s.average,
                                      ),
                                    ),
                                  ],
                                ),
                      const SizedBox(height: AppSpacing.md),
                      // ── Attendance ─────────────────────────────────
                      _SectionLabel('Présences'),
                      const SizedBox(height: AppSpacing.xs),
                      _AttendanceSummary(report: ap.report),
                      const SizedBox(height: AppSpacing.md),
                      // ── Class info ─────────────────────────────────
                      _SectionLabel('Informations de classe'),
                      const SizedBox(height: AppSpacing.xs),
                      _ClassInfoCard(child: _selectedChild!),
                    ],
                  ],
                ),
    );
  }
}

// ── Sub-widgets ─────────────────────────────────────────────────────────────

class _ChildInfoCard extends StatelessWidget {
  const _ChildInfoCard({required this.child});
  final StudentModel child;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.gradient,
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white24,
            child: Text(
              child.firstName.isNotEmpty
                  ? child.firstName[0].toUpperCase()
                  : '?',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(child.fullName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                if (child.className != null)
                  Text(child.className!,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 13)),
                Text('Statut: ${child.status}',
                    style: const TextStyle(
                        color: Colors.white60, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OverallAvgCard extends StatelessWidget {
  const _OverallAvgCard({required this.avg});
  final double? avg;

  @override
  Widget build(BuildContext context) {
    final color = (avg ?? 0) >= 10 ? AppColors.success : AppColors.error;
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Row(
        children: [
          Icon(Icons.star_half_outlined, color: color, size: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Moyenne générale',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 13)),
                Text(
                  avg != null ? avg!.toStringAsFixed(1) : '—',
                  style: TextStyle(
                      color: color,
                      fontSize: 28,
                      fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.small),
            ),
            child: Text(
              (avg ?? 0) >= 16
                  ? 'Très bien'
                  : (avg ?? 0) >= 14
                      ? 'Bien'
                      : (avg ?? 0) >= 10
                          ? 'Passable'
                          : 'Insuffisant',
              style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({required this.name, required this.avg});
  final String name;
  final double? avg;

  @override
  Widget build(BuildContext context) {
    final color = (avg ?? 0) >= 10 ? AppColors.success : AppColors.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          const Icon(Icons.book_outlined,
              size: 16, color: AppColors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(name, style: const TextStyle(fontSize: 13))),
          Text(
            avg?.toStringAsFixed(1) ?? '—',
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _AttendanceSummary extends StatelessWidget {
  const _AttendanceSummary({required this.report});
  final Map<String, dynamic> report;

  @override
  Widget build(BuildContext context) {
    final overall = report['overall'] as Map<String, dynamic>?;
    final present = overall?['total_present'] ?? 0;
    final absent = overall?['total_absent'] ?? 0;
    final late = overall?['total_late'] ?? 0;
    final rate = overall?['attendance_rate'] ?? 0;

    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _AttStat(
              label: 'Présents',
              value: '$present',
              color: AppColors.success),
          _AttStat(
              label: 'Absents',
              value: '$absent',
              color: AppColors.error),
          _AttStat(
              label: 'Retards',
              value: '$late',
              color: AppColors.warning),
          _AttStat(
              label: 'Taux',
              value: '$rate%',
              color: AppColors.primary),
        ],
      ),
    );
  }
}

class _AttStat extends StatelessWidget {
  const _AttStat(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 22)),
        Text(label,
            style: TextStyle(
                fontSize: 11,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.6))),
      ],
    );
  }
}

class _ClassInfoCard extends StatelessWidget {
  const _ClassInfoCard({required this.child});
  final StudentModel child;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoLine(label: 'Classe', value: child.className ?? '—'),
          _InfoLine(
              label: 'Inscription',
              value: child.enrollmentDate != null
                  ? '${child.enrollmentDate!.day.toString().padLeft(2, '0')}/${child.enrollmentDate!.month.toString().padLeft(2, '0')}/${child.enrollmentDate!.year}'
                  : '—'),
          _InfoLine(label: 'Statut', value: child.status),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Text('$label: ',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 13)),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 15,
          weight: FontWeight.w700,
        ));
  }
}
