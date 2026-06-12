import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_model.dart';
import 'package:profexcellent/features/shared/media/data/models/media_item_model.dart';

/// Displays all media (video, PDF) attached to a lesson.
/// Pulls from the lesson's files via ClassroomProvider (reuses existing data).
class LessonMediaScreen extends StatelessWidget {
  const LessonMediaScreen({
    super.key,
    required this.lesson,
    required this.mediaItems,
  });

  final LessonModel lesson;
  final List<MediaItemModel> mediaItems;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(lesson.title),
        actions: [
          IconButton(
            icon: const Icon(Icons.video_library_outlined),
            tooltip: 'media.videos'.tr(),
            onPressed: null,
          ),
        ],
      ),
      body: mediaItems.isEmpty
          ? ProfEmptyState(
              icon: Icons.play_circle_outline,
              title: 'media.empty_title'.tr(),
              subtitle: 'media.empty_sub'.tr(),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: mediaItems.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (_, i) => _MediaCard(item: mediaItems[i]),
            ),
    );
  }
}

class _MediaCard extends StatelessWidget {
  const _MediaCard({required this.item});

  final MediaItemModel item;

  IconData _typeIcon(MediaItemType t) {
    switch (t) {
      case MediaItemType.video:
        return Icons.play_circle_filled_outlined;
      case MediaItemType.pdf:
        return Icons.picture_as_pdf_outlined;
      case MediaItemType.audio:
        return Icons.graphic_eq_outlined;
      case MediaItemType.link:
        return Icons.link_outlined;
    }
  }

  Color _typeColor(MediaItemType t) {
    switch (t) {
      case MediaItemType.video:
        return AppColors.primary;
      case MediaItemType.pdf:
        return AppColors.error;
      case MediaItemType.audio:
        return AppColors.success;
      case MediaItemType.link:
        return AppColors.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _typeColor(item.type);

    return ProfCard(
      variant: ProfCardVariant.elevated,
      onTap: () {
        if (item.type == MediaItemType.video) {
          context.push('/classroom/video-player',
              extra: item);
        }
      },
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
            child: Icon(_typeIcon(item.type), color: color, size: 28),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                if (item.durationLabel.isNotEmpty)
                  Text(item.durationLabel,
                      style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6))),
              ],
            ),
          ),
          if (item.isOfflineCached)
            const Icon(Icons.offline_pin_outlined,
                color: AppColors.success, size: 20),
        ],
      ),
    );
  }
}
