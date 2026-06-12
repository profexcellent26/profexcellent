import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_file_model.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';

/// List of files attached to a lesson + upload interface.
class LessonFilesScreen extends StatefulWidget {
  const LessonFilesScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<LessonFilesScreen> createState() => _LessonFilesScreenState();
}

class _LessonFilesScreenState extends State<LessonFilesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClassroomProvider>().loadFiles(widget.lessonId);
    });
  }

  Future<void> _uploadFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'mp4', 'jpg', 'jpeg', 'png', 'docx'],
    );
    if (result == null || result.files.single.path == null) return;
    final file = result.files.single;
    if (!mounted) return;
    await context.read<ClassroomProvider>().uploadFile(
          widget.lessonId,
          file.path!,
          file.name,
        );
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<ClassroomProvider>();
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        // Handle
        const SizedBox(height: AppSpacing.sm),
        Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        // Header
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              const Icon(Icons.folder_open_outlined),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'classroom.lesson_files'.tr(),
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              FilledButton.icon(
                onPressed: _uploadFile,
                icon: const Icon(Icons.upload_file, size: 18),
                label: Text('classroom.upload'.tr()),
              ),
            ],
          ),
        ),
        // Upload progress
        if (cp.uploadProgress > 0 && cp.uploadProgress < 1) ...[
          const SizedBox(height: AppSpacing.xs),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: LinearProgressIndicator(value: cp.uploadProgress),
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        const Divider(height: 1),
        // File list
        Expanded(
          child: cp.filesLoading
              ? const ProfSkeletonLoader(itemCount: 5)
              : cp.files.isEmpty
                  ? const ProfEmptyState(
                      icon: Icons.folder_open_outlined,
                      title: 'Aucun fichier',
                      subtitle: 'Ajoutez des fichiers à cette leçon.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      itemCount: cp.files.length,
                      separatorBuilder: (_, __) =>
                          const Divider(height: 1),
                      itemBuilder: (_, i) =>
                          _FileRow(file: cp.files[i]),
                    ),
        ),
      ],
    );
  }
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.file});

  final LessonFileModel file;

  IconData _icon(LessonFileType t) {
    switch (t) {
      case LessonFileType.pdf:
        return Icons.picture_as_pdf_outlined;
      case LessonFileType.video:
        return Icons.videocam_outlined;
      case LessonFileType.image:
        return Icons.image_outlined;
      case LessonFileType.other:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.read<ClassroomProvider>();

    return ListTile(
      leading: Icon(_icon(file.type), color: AppColors.primary),
      title: Text(
        file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(file.sizeLabel),
      trailing: IconButton(
        icon: const Icon(Icons.delete_outline, color: AppColors.error),
        onPressed: () => _confirmDelete(context, cp),
      ),
    );
  }

  void _confirmDelete(BuildContext context, ClassroomProvider cp) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le fichier ?'),
        content: Text(file.name),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () {
              cp.deleteFile(file.id);
              Navigator.of(ctx).pop();
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}
