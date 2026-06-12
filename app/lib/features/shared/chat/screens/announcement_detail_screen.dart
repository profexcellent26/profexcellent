import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/notifications/data/models/announcement_model.dart';

class AnnouncementDetailScreen extends StatelessWidget {
  const AnnouncementDetailScreen({
    super.key,
    required this.announcement,
  });
  final AnnouncementModel announcement;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy, HH:mm');
    final (priorityColor, priorityBg, priorityLabel) =
        switch (announcement.priority) {
      'urgent' => (
          Colors.white,
          AppColors.error,
          'announcements.priority.urgent'.tr(),
        ),
      'high' => (
          Colors.white,
          Colors.amber.shade700,
          'announcements.priority.high'.tr(),
        ),
      _ => (
          AppColors.primary,
          AppColors.primary.withValues(alpha: 0.1),
          'announcements.priority.normal'.tr(),
        ),
    };

    return Scaffold(
      appBar: AppBar(title: Text('announcements.title'.tr())),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Priority banner
            if (announcement.priority != 'normal')
              Container(
                width: double.infinity,
                color: priorityBg,
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                child: Text(
                  priorityLabel,
                  style: TextStyle(
                    color: priorityColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            // Image header
            if (announcement.imageUrl != null &&
                announcement.imageUrl!.isNotEmpty)
              SizedBox(
                width: double.infinity,
                height: 200,
                child: Image.network(
                  announcement.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: AppColors.primary.withValues(alpha: 0.1)),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Priority chip
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: priorityBg,
                      borderRadius:
                          BorderRadius.circular(AppRadius.small),
                    ),
                    child: Text(
                      priorityLabel,
                      style: TextStyle(
                          color: priorityColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  // Title
                  Text(
                    announcement.title,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 22,
                      weight: FontWeight.w900,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  // Meta
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        announcement.authorName ?? '',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                      const Spacer(),
                      const Icon(Icons.schedule_outlined,
                          size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(
                        announcement.publishedAt != null
                            ? fmt.format(announcement.publishedAt!)
                            : '',
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  // Target
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      const Icon(Icons.people_outline,
                          size: 14, color: AppColors.primary),
                      Text(
                        _targetLabel(announcement),
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const Divider(),
                  const SizedBox(height: AppSpacing.sm),
                  // Body
                  Text(
                    announcement.body,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 15,
                      weight: FontWeight.w400,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.85),
                    ),
                  ),
                  if (announcement.expiresAt != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      '${'announcements.expires_at'.tr()}: ${fmt.format(announcement.expiresAt!)}',
                      style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                          fontStyle: FontStyle.italic),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _targetLabel(AnnouncementModel a) {
    return switch (a.targetType) {
      'role' =>
        'announcements.target.role'.tr() + (a.targetValue != null ? ': ${a.targetValue}' : ''),
      'class' =>
        'announcements.target.class'.tr() + (a.targetValue != null ? ' ${a.targetValue}' : ''),
      _ => 'announcements.target.all'.tr(),
    };
  }
}
