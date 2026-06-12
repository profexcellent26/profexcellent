import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/screen_header.dart';
import '../groups/services/groups_service.dart';
import 'controllers/courses_controller.dart';
import 'new_course_drawer.dart';
import 'services/courses_service.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<CoursesController>(
      create: (_) => CoursesController(sl<CoursesService>())..load(),
      child: const _CoursesView(),
    );
  }
}

class _CoursesView extends StatefulWidget {
  const _CoursesView();

  @override
  State<_CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends State<_CoursesView> {
  Future<List<({int id, String name})>>? _groupOptionsFuture;

  @override
  void initState() {
    super.initState();
    _groupOptionsFuture = _loadGroupOptions();
  }

  Future<List<({int id, String name})>> _loadGroupOptions() async {
    try {
      final items = await sl<GroupsService>().list();
      return items
          .whereType<Map<String, dynamic>>()
          .map((g) => (id: ((g['id'] as num?) ?? 0).toInt(), name: (g['nom'] as String?) ?? ''))
          .where((g) => g.id > 0)
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CoursesController>();

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Courses',
            actions: [
              FilledButton.icon(
                onPressed: () => _openNewCourse(context, ctrl),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('New course'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _CoursesBody(ctrl: ctrl),
        ],
      ),
    );
  }

  Future<void> _openNewCourse(BuildContext context, CoursesController ctrl) async {
    final groups = await _groupOptionsFuture;
    if (!context.mounted) return;
    await AppRightDrawer.open(
      context,
      NewCourseDrawer(
        groupOptions: groups ?? const [],
        onCreated: () {
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Course created')),
          );
          ctrl.load();
        },
      ),
    );
  }
}

class _CoursesBody extends StatelessWidget {
  const _CoursesBody({required this.ctrl});
  final CoursesController ctrl;

  @override
  Widget build(BuildContext context) {
    if (ctrl.loading) return const _GridSkeleton();
    if (ctrl.error != null) {
      return _ErrorBlock(error: ctrl.error!, onRetry: ctrl.load);
    }
    if (ctrl.isEmpty) {
      return Container(
        decoration: AppDecorations.card(),
        padding: const EdgeInsets.all(40),
        child: Column(
          children: [
            Icon(Icons.collections_bookmark_outlined, size: 36, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text('No courses yet', style: AppTextStyles.sectionTitle(context)),
            const SizedBox(height: 6),
            Text('Click "New course" to start building your curriculum.',
                style: AppTextStyles.muted(context)),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final cross = c.maxWidth >= 960 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cross,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 220,
          ),
          itemCount: ctrl.items.length,
          itemBuilder: (context, i) => _CourseCard(course: ctrl.items[i], onDelete: () => ctrl.remove(ctrl.items[i].id)),
        );
      },
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final cross = c.maxWidth >= 960 ? 2 : 1;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cross,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 220,
          ),
          itemCount: 4,
          itemBuilder: (_, __) => Container(
            decoration: AppDecorations.card(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 18, color: AppColors.background),
                const SizedBox(height: 12),
                Container(height: 12, color: AppColors.background),
                const Spacer(),
                Container(height: 6, color: AppColors.background),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: AppDecorations.card(),
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: AppColors.dangerFg, size: 32),
          const SizedBox(height: 12),
          Text('Couldn\'t load courses', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 6),
          Text(error.toString(), style: AppTextStyles.muted(context), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh, size: 16), label: const Text('Retry')),
        ],
      ),
    );
  }
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({required this.course, required this.onDelete});

  final CourseDto course;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final progress = course.lessonCount == 0 ? 0.0 : course.completedLessonCount / course.lessonCount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  course.title,
                  style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w600, fontSize: 15),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_horiz, color: AppColors.textSecondary),
                onSelected: (v) {
                  if (v == 'del') onDelete();
                  if (v == 'view') context.push('/courses/${course.id}');
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'view', child: Text('View lessons')),
                  PopupMenuItem(value: 'del', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (course.subject.isNotEmpty)
                Chip(visualDensity: VisualDensity.compact, label: Text(course.subject, style: AppTextStyles.small(context))),
              for (final g in course.groups.take(2))
                Chip(visualDensity: VisualDensity.compact, label: Text(g.name, style: AppTextStyles.small(context))),
              if (course.groups.length > 2)
                Chip(visualDensity: VisualDensity.compact, label: Text('+${course.groups.length - 2}', style: AppTextStyles.small(context))),
            ],
          ),
          const Spacer(),
          Text(
            '${course.completedLessonCount} of ${course.lessonCount} lessons completed',
            style: AppTextStyles.small(context),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress, minHeight: 6),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('${course.lessonCount} lessons · Updated ${_shortDate(course.updatedAt)}', style: AppTextStyles.muted(context)),
              const Spacer(),
              TextButton(onPressed: () => context.push('/courses/${course.id}'), child: const Text('View lessons')),
            ],
          ),
        ],
      ),
    );
  }

  String _shortDate(String iso) {
    if (iso.isEmpty) return '—';
    return iso.length >= 10 ? iso.substring(0, 10) : iso;
  }
}
