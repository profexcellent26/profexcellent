import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_model.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'package:profexcellent/features/shared/classroom/screens/lesson_form_screen.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Lists all lessons for the current school/teacher — the entry point.
/// Route: /school-admin/classroom  or  /teacher/classroom
class ClassroomHubScreen extends StatefulWidget {
  const ClassroomHubScreen({super.key});

  @override
  State<ClassroomHubScreen> createState() => _ClassroomHubScreenState();
}

class _ClassroomHubScreenState extends State<ClassroomHubScreen> {
  String _search = '';
  String? _classFilter;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
      await _reload();
    });
  }

  Future<void> _reload() async {
    await context.read<ClassroomProvider>().loadLessons(
          classId: _classFilter,
          search: _search.isEmpty ? null : _search,
        );
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<ClassroomProvider>();
    final sp = context.watch<StudentProvider>();
    final auth = context.read<AuthProvider>().user;
    final canEdit =
        auth?.role == 'school_admin' || auth?.role == 'teacher';

    return Scaffold(
      appBar: AppBar(
        title: Text('classroom.title'.tr()),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.add),
              tooltip: 'classroom.new_lesson'.tr(),
              onPressed: () => _openForm(context),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ProfSearchBar(
                  hint: 'classroom.search_hint'.tr(),
                  onChanged: (v) {
                    _search = v;
                    _reload();
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                // Class filter chips
                if (sp.classes.isNotEmpty)
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        _FilterChip(
                          label: 'Toutes',
                          selected: _classFilter == null,
                          onTap: () =>
                              setState(() => _classFilter = null),
                        ),
                        ...sp.classes.map((c) => _FilterChip(
                              label: c.name,
                              selected: _classFilter == c.id,
                              onTap: () {
                                setState(() => _classFilter = c.id);
                                _reload();
                              },
                            )),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: cp.state == ClassroomUiState.loading
                ? const ProfSkeletonLoader(itemCount: 6)
                : cp.lessons.isEmpty
                    ? ProfEmptyState(
                        icon: Icons.book_outlined,
                        title: 'classroom.empty_title'.tr(),
                        subtitle: 'classroom.empty_sub'.tr(),
                        actionLabel: canEdit
                            ? 'classroom.new_lesson'.tr()
                            : null,
                        onAction:
                            canEdit ? () => _openForm(context) : null,
                      )
                    : RefreshIndicator(
                        onRefresh: _reload,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs),
                          itemCount: cp.lessons.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (_, i) => _LessonCard(
                            lesson: cp.lessons[i],
                            canEdit: canEdit,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _openForm(BuildContext context, [LessonModel? lesson]) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LessonFormScreen(lesson: lesson),
    ));
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.canEdit});

  final LessonModel lesson;
  final bool canEdit;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.elevated,
      onTap: () {
        final role = context.read<AuthProvider>().user?.role;
        final base =
            role == 'teacher' ? '/teacher' : '/school-admin';
        context.push('$base/classroom-viewer/${lesson.id}');
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
          child: const Icon(Icons.book_outlined, color: AppColors.primary),
        ),
        title: Text(
          lesson.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (lesson.subjectName != null)
              Text(lesson.subjectName!,
                  style: const TextStyle(fontSize: 12)),
            Row(
              children: [
                if (lesson.filesCount > 0)
                  _Badge(
                      label: '${lesson.filesCount} fichiers',
                      icon: Icons.attach_file),
                if (lesson.annotationsCount > 0)
                  _Badge(
                      label: '${lesson.annotationsCount} notes',
                      icon: Icons.edit_outlined),
              ],
            )
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.icon});
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 6, top: 4),
      padding:
          const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: AppColors.primary),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        showCheckmark: false,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
