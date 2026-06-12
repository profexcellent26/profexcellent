import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/constants/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_drawer.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/group_icon.dart';
import '../../core/widgets/screen_header.dart';
import '../../core/widgets/status_badge.dart';
import '../groups/services/groups_service.dart';
import 'add_lesson_drawer.dart';
import 'controllers/lessons_controller.dart';
import 'services/lessons_service.dart';

class LessonsScreen extends StatelessWidget {
  const LessonsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LessonsController>(
      create: (_) => LessonsController(sl<LessonsService>(), sl<GroupsService>())..loadData(),
      child: _LessonsView(),
    );
  }
}

class _LessonsView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<LessonsController>();

    return AppShellPage(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ScreenHeader(
            title: 'Lessons',
            actions: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<int?>(
                  // ignore: deprecated_member_use
                  value: ctrl.filterGroupId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Group'),
                  items: [
                    const DropdownMenuItem<int?>(value: null, child: Text('All groups', overflow: TextOverflow.ellipsis)),
                    for (final g in ctrl.groupOptions)
                      DropdownMenuItem<int?>(
                        value: ((g['id'] as num?) ?? 0).toInt(),
                        child: Text((g['nom'] as String?) ?? '', overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => ctrl.setFilterGroup(v),
                ),
              ),
              FilledButton.icon(
                onPressed: () => AppRightDrawer.open(
                  context,
                  AddLessonDrawer(onCreated: () => context.read<LessonsController>().loadData()),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add lesson'),
              ),
            ],
          ),
          if (ctrl.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(ctrl.error!, style: TextStyle(color: AppColors.dangerFg, fontSize: 13)),
            ),
          const SizedBox(height: 20),
          if (ctrl.isLoading && ctrl.lessons.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (ctrl.lessons.isEmpty)
            Expanded(child: Center(child: Text('No lessons yet.', style: AppTextStyles.muted(context))))
          else
            Expanded(
              child: ListView.separated(
                itemCount: ctrl.lessons.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (_, i) => _LessonCard(lesson: ctrl.lessons[i], groupLabel: ctrl.groupLabel),
              ),
            ),
        ],
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.lesson, required this.groupLabel});

  final Map<String, dynamic> lesson;
  final String Function(int?) groupLabel;

  @override
  Widget build(BuildContext context) {
    final title = (lesson['title'] as String?) ?? '';
    final gid = (lesson['groupe_id'] as num?)?.toInt();
    final gname = groupLabel(gid);
    final date = (lesson['lesson_date'] as String?) ?? (lesson['created_at'] as String?) ?? '';
    final filePath = lesson['file_path'] as String?;
    final mime = (lesson['mime_type'] as String?) ?? '';
    final hasFile = filePath != null && filePath.toString().isNotEmpty;
    final isPdf = mime.contains('pdf');
    final isVideo = mime.startsWith('video/');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(),
      child: Row(
        children: [
          GroupDot(tintKey: gname.isNotEmpty ? gname : title, size: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500, fontSize: 15)),
                const SizedBox(height: 4),
                Text(
                  '${gname.isEmpty ? '—' : gname} · $date',
                  style: AppTextStyles.muted(context),
                ),
              ],
            ),
          ),
          _AttachmentCounts(hasFile: hasFile, isPdf: isPdf, isVideo: isVideo),
          const SizedBox(width: 16),
          if (!hasFile)
            const StatusBadge(label: 'Draft', tone: BadgeTone.neutral)
          else
            const StatusBadge(label: 'Published', tone: BadgeTone.success, dot: true),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Edit',
            iconSize: 16,
            color: AppColors.textSecondary,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {},
          ),
          IconButton(
            tooltip: 'Delete',
            iconSize: 16,
            color: AppColors.textSecondary,
            icon: const Icon(Icons.delete_outline),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}

class _AttachmentCounts extends StatelessWidget {
  const _AttachmentCounts({required this.hasFile, required this.isPdf, required this.isVideo});

  final bool hasFile;
  final bool isPdf;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    if (!hasFile) {
      return const SizedBox.shrink();
    }
    final icon = isPdf
        ? Icons.picture_as_pdf_outlined
        : isVideo
            ? Icons.play_circle_outline
            : Icons.attach_file;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.textSecondary),
        const SizedBox(width: 3),
        Text('1', style: AppTextStyles.small(context)),
      ],
    );
  }
}
