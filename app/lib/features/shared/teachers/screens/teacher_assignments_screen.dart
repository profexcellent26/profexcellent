import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/teachers/providers/teacher_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

class TeacherAssignmentsScreen extends StatefulWidget {
  const TeacherAssignmentsScreen({super.key, required this.teacherId});
  final String teacherId;

  @override
  State<TeacherAssignmentsScreen> createState() =>
      _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState
    extends State<TeacherAssignmentsScreen> {
  String _academicYear = '';
  bool _saving = false;

  // subject_id → Set<class_id>
  final Map<String, Set<String>> _selected = {};

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _academicYear = '${now.year}-${now.year + 1}';
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<TimetableProvider>().loadSubjects();
      await context.read<StudentProvider>().loadClasses();
      await context
          .read<TeacherProvider>()
          .loadAssignments(widget.teacherId, academicYear: _academicYear);
      _initSelectionFromCurrent();
    });
  }

  void _initSelectionFromCurrent() {
    final assignments =
        context.read<TeacherProvider>().assignments;
    _selected.clear();
    for (final a in assignments) {
      _selected.putIfAbsent(a.subjectId, () => {}).add(a.classId);
    }
    setState(() {});
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final assignmentsList = <Map<String, String>>[];
    _selected.forEach((subjectId, classIds) {
      for (final classId in classIds) {
        assignmentsList.add({
          'subject_id': subjectId,
          'class_id': classId,
        });
      }
    });
    final prov = context.read<TeacherProvider>();
    await prov.saveAssignments(
        widget.teacherId, assignmentsList, _academicYear);
    if (mounted) {
      if (prov.state == TeacherUiState.error) {
        ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.error,
            message: (prov.errorKey ?? 'app.error.generic').tr());
      } else {
        ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'teachers.assignments.save'.tr());
        context.pop();
      }
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final ttProv = context.watch<TimetableProvider>();
    final spProv = context.watch<StudentProvider>();
    final subjects = ttProv.subjects;
    final classes = spProv.classes;

    final loading = subjects.isEmpty || classes.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text('teachers.assignments.title'.tr()),
        actions: [
          TextButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: AppColors.primary),
                  )
                : Text(
                    'teachers.assignments.save'.tr(),
                    style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700),
                  ),
          ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.listItem, itemCount: 6)
          : Column(
              children: [
                _AcademicYearBar(
                  year: _academicYear,
                  onChanged: (y) async {
                    setState(() => _academicYear = y);
                    await context
                        .read<TeacherProvider>()
                        .loadAssignments(widget.teacherId,
                            academicYear: y);
                    _initSelectionFromCurrent();
                  },
                ),
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: subjects.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, i) {
                      final subj = subjects[i];
                      final selectedClasses =
                          _selected[subj.id] ?? {};
                      return _SubjectAssignmentCard(
                        subject: subj,
                        classes: classes,
                        selectedClassIds: selectedClasses,
                        onToggleClass: (classId, selected) {
                          setState(() {
                            final set =
                                _selected.putIfAbsent(subj.id, () => {});
                            if (selected) {
                              set.add(classId);
                            } else {
                              set.remove(classId);
                              if (set.isEmpty) _selected.remove(subj.id);
                            }
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _AcademicYearBar extends StatelessWidget {
  const _AcademicYearBar({required this.year, required this.onChanged});
  final String year;
  final void Function(String) onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final years =
        List.generate(3, (i) => '${now.year - i}-${now.year - i + 1}');
    return Container(
      color: Theme.of(context).colorScheme.surface,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      child: DropdownButtonFormField<String>(
        value: year.isEmpty ? years.first : year,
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
      ),
    );
  }
}

class _SubjectAssignmentCard extends StatelessWidget {
  const _SubjectAssignmentCard({
    required this.subject,
    required this.classes,
    required this.selectedClassIds,
    required this.onToggleClass,
  });

  final SubjectModel subject;
  final List<ClassModel> classes;
  final Set<String> selectedClassIds;
  final void Function(String classId, bool selected) onToggleClass;

  @override
  Widget build(BuildContext context) {
    final subjectColor = _hexColor(subject.colorHex);

    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: subjectColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.small),
                ),
                child: Text(
                  subject.name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: subjectColor,
                    size: 14,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (subject.code != null && subject.code!.isNotEmpty)
                Text(
                  subject.code!,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                    size: 12,
                    weight: FontWeight.w400,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (classes.isEmpty)
            Text(
              'classes.empty'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context)
                    .colorScheme
                    .onSurface
                    .withValues(alpha: 0.5),
                size: 13,
                weight: FontWeight.w400,
              ),
            )
          else
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: classes.map((cls) {
                final isSelected = selectedClassIds.contains(cls.id);
                return FilterChip(
                  label: Text(cls.displayName),
                  selected: isSelected,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  checkmarkColor: AppColors.primary,
                  labelStyle: AppTextStyles.forLocale(
                    context,
                    color: isSelected
                        ? AppColors.primary
                        : Theme.of(context).colorScheme.onSurface,
                    size: 13,
                    weight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  ),
                  onSelected: (v) => onToggleClass(cls.id, v),
                );
              }).toList(),
            ),
        ],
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
