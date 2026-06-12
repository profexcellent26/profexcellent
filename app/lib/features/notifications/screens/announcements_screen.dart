import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/screens/announcement_detail_screen.dart';
import 'package:profexcellent/features/notifications/data/models/announcement_model.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() =>
      _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadAnnouncements();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();
    final auth = context.watch<AuthProvider>().user;
    final isAdmin = auth?.role == 'school_admin';
    final loading =
        prov.state == NotificationUiState.loading &&
            prov.announcements.isEmpty;

    return Scaffold(
      appBar: AppBar(title: Text('announcements.title'.tr())),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/announcements/new'),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: Text('announcements.create'.tr()),
            )
          : null,
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.listItem)
          : prov.announcements.isEmpty
              ? ProfEmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'announcements.empty.title'.tr(),
                  subtitle: 'announcements.empty.subtitle'.tr(),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: prov.loadAnnouncements,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: prov.announcements.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) =>
                        _AnnouncementCard(
                      ann: prov.announcements[i],
                      isAdmin: isAdmin,
                      onArchive: () =>
                          prov.archiveAnnouncement(prov.announcements[i].id),
                    ),
                  ),
                ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.ann,
    required this.isAdmin,
    required this.onArchive,
  });
  final AnnouncementModel ann;
  final bool isAdmin;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd MMM yyyy');
    final (prBg, prText, prLabel) = switch (ann.priority) {
      'urgent' => (AppColors.error, Colors.white, 'URGENT'),
      'high' => (
          Colors.amber.shade700,
          Colors.white,
          'ÉLEVÉE'
        ),
      _ => (
          AppColors.primary.withValues(alpha: 0.1),
          AppColors.primary,
          'NORMAL'
        ),
    };

    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AnnouncementDetailScreen(announcement: ann),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            if (ann.imageUrl != null && ann.imageUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.medium)),
                child: SizedBox(
                  width: double.infinity,
                  height: 140,
                  child: Image.network(
                    ann.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      child: const Icon(Icons.campaign_outlined,
                          size: 40, color: AppColors.primary),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: prBg,
                          borderRadius: BorderRadius.circular(
                              AppRadius.small),
                        ),
                        child: Text(
                          prLabel,
                          style: TextStyle(
                              color: prText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                      const Spacer(),
                      if (isAdmin)
                        IconButton(
                          icon: const Icon(Icons.archive_outlined,
                              color: Colors.grey, size: 18),
                          onPressed: onArchive,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    ann.title,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 15,
                      weight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    ann.body,
                    style: const TextStyle(
                        fontSize: 13, color: Colors.grey),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.secondary
                              .withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(
                              AppRadius.small),
                        ),
                        child: Text(
                          _targetLabel(ann),
                          style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.secondary),
                        ),
                      ),
                      const Spacer(),
                      if (ann.publishedAt != null)
                        Text(
                          fmt.format(ann.publishedAt!),
                          style: const TextStyle(
                              fontSize: 11, color: Colors.grey),
                        ),
                    ],
                  ),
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
      'role' => 'announcements.target.role'.tr() +
          (a.targetValue != null ? ': ${a.targetValue}' : ''),
      'class' => 'announcements.target.class'.tr() +
          (a.targetValue != null ? ' ${a.targetValue}' : ''),
      _ => 'announcements.target.all'.tr(),
    };
  }
}
