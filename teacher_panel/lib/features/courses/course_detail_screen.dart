import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/screen_header.dart';
import 'controllers/courses_controller.dart';
import 'services/courses_service.dart';

class CourseDetailScreen extends StatelessWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  @override
  Widget build(BuildContext context) {
    final id = int.tryParse(courseId) ?? 0;
    return ChangeNotifierProvider<CourseDetailController>(
      create: (_) => CourseDetailController(sl<CoursesService>(), id)..load(),
      child: _CourseDetailView(courseId: id),
    );
  }
}

class _CourseDetailView extends StatelessWidget {
  const _CourseDetailView({required this.courseId});
  final int courseId;

  IconData _iconFor(String mime) {
    final m = mime.toLowerCase();
    if (m.contains('pdf')) return Icons.picture_as_pdf_outlined;
    if (m.contains('video') || m.contains('mp4')) return Icons.play_circle_outline;
    if (m.contains('image')) return Icons.image_outlined;
    if (m.contains('word') || m.contains('document')) return Icons.description_outlined;
    return Icons.article_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<CourseDetailController>();
    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.go('/courses')),
              Expanded(
                child: ScreenHeader(
                  title: 'Course #$courseId',
                  subtitle: '${ctrl.lessons.length} lessons',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Lessons (drag to reorder)', style: AppTextStyles.sectionTitle(context)),
          const SizedBox(height: 12),
          if (ctrl.loading) ...[
            for (int i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(height: 56, decoration: AppDecorations.card()),
              ),
          ] else if (ctrl.error != null) ...[
            Container(
              decoration: AppDecorations.card(),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.error_outline, color: AppColors.dangerFg, size: 28),
                  const SizedBox(height: 8),
                  Text(ctrl.error.toString(), style: AppTextStyles.small(context), textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  FilledButton.icon(onPressed: ctrl.load, icon: const Icon(Icons.refresh, size: 16), label: const Text('Retry')),
                ],
              ),
            ),
          ] else if (ctrl.lessons.isEmpty) ...[
            Container(
              decoration: AppDecorations.card(),
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Icon(Icons.article_outlined, size: 32, color: AppColors.textMuted),
                  const SizedBox(height: 8),
                  Text('No lessons in this course yet', style: AppTextStyles.muted(context)),
                ],
              ),
            ),
          ] else
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: ctrl.lessons.length,
              onReorder: (oldI, newI) async {
                try {
                  await ctrl.reorder(oldI, newI);
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reorder failed: $e')));
                }
              },
              itemBuilder: (context, index) {
                final lesson = ctrl.lessons[index];
                return Card(
                  key: ValueKey(lesson.lessonId),
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ReorderableDragStartListener(
                          index: index,
                          child: Icon(Icons.drag_handle, color: AppColors.textMuted),
                        ),
                        const SizedBox(width: 8),
                        Icon(_iconFor(lesson.mimeType)),
                      ],
                    ),
                    title: Text(lesson.title),
                    subtitle: Text(
                      lesson.lessonDate.isEmpty ? lesson.mimeType : '${lesson.mimeType} · ${lesson.lessonDate}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () async {
                        try {
                          await ctrl.removeLesson(lesson.lessonId);
                        } catch (e) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Remove failed: $e')));
                        }
                      },
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
