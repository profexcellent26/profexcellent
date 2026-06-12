import 'package:flutter/material.dart';

import '../models/lesson_model.dart';
import 'student_subject_colors.dart';

const Color _kBrandPurple = Color(0xFF534AB7);

enum LessonCardVariant {
  /// Dashboard “recent lessons” (dot + compact meta).
  dashboard,

  /// `/student/lessons` list (left strip + PDF/video counts).
  lessonsList,
}

/// Lesson row for dashboard / lesson lists.
class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    this.variant = LessonCardVariant.dashboard,
    this.onTap,
  });

  final LessonModel lesson;
  final LessonCardVariant variant;
  final VoidCallback? onTap;

  String _dateLabel(BuildContext context) {
    if (lesson.dateLabel != null && lesson.dateLabel!.trim().isNotEmpty) {
      final parsed = DateTime.tryParse(lesson.dateLabel!);
      if (parsed != null) {
        return MaterialLocalizations.of(context).formatShortDate(parsed.toLocal());
      }
      return lesson.dateLabel!;
    }
    if (lesson.createdAt != null) {
      return MaterialLocalizations.of(context)
          .formatShortDate(lesson.createdAt!.toLocal());
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    if (variant == LessonCardVariant.lessonsList) {
      return _lessonsListCard(context);
    }
    return _dashboardCard(context);
  }

  Widget _dashboardCard(BuildContext context) {
    final dotColor = studentSubjectStripColor(lesson.colorIndex);
    final dateText = _dateLabel(context);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 10,
                margin: const EdgeInsets.only(top: 5),
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lesson.title ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${lesson.subjectName ?? ''} · $dateText',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    if (lesson.attachmentCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Icon(Icons.attach_file,
                                size: 14, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              '${lesson.attachmentCount}',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              if (lesson.isNew)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _kBrandPurple.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'New',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: _kBrandPurple,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _lessonsListCard(BuildContext context) {
    final stripColor = studentSubjectStripColor(lesson.colorIndex);
    final dateText = _dateLabel(context);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: stripColor),
              Expanded(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson.title ?? '',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              [
                                lesson.subjectName ?? '',
                                lesson.teacherName ?? '',
                                dateText,
                              ].where((e) => e.isNotEmpty).join(' · '),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (lesson.pdfCount > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.picture_as_pdf_rounded,
                                    size: 16, color: Colors.red.shade700),
                                const SizedBox(width: 4),
                                Text('${lesson.pdfCount}',
                                    style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade800)),
                              ],
                            ),
                          if (lesson.videoCount > 0)
                            Padding(
                              padding: EdgeInsets.only(top: lesson.pdfCount > 0 ? 6 : 0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.videocam_rounded,
                                      size: 16,
                                      color: Colors.blue.shade700),
                                  const SizedBox(width: 4),
                                  Text('${lesson.videoCount}',
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade800)),
                                ],
                              ),
                            ),
                          if (lesson.isNew)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _kBrandPurple.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'New',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _kBrandPurple,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
