import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/notifications/data/models/notification_model.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().loadNotifications();
    });
  }

  void _onScroll() {
    if (_scroll.position.pixels >
        _scroll.position.maxScrollExtent - 200) {
      context
          .read<NotificationProvider>()
          .loadNotifications(append: true);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();
    final auth = context.watch<AuthProvider>().user;
    final loading =
        prov.state == NotificationUiState.loading &&
            prov.notifications.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text('notifications.title'.tr()),
        actions: [
          if (prov.unreadCount > 0)
            TextButton(
              onPressed: () {
                if (auth != null) {
                  prov.markAllRead(auth.id);
                }
              },
              child: Text(
                'notifications.mark_all_read'.tr(),
                style: const TextStyle(
                    color: AppColors.primary, fontSize: 12),
              ),
            ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(
              variant: ProfSkeletonVariant.listItem)
          : prov.notifications.isEmpty
              ? ProfEmptyState(
                  icon: Icons.notifications_outlined,
                  title: 'notifications.empty.title'.tr(),
                  subtitle: 'notifications.empty.subtitle'.tr(),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: prov.loadNotifications,
                  child: ListView.builder(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.xs),
                    itemCount:
                        _groupedCount(prov.notifications) +
                            (prov.loadingMore ? 1 : 0),
                    itemBuilder: (ctx, i) {
                      if (prov.loadingMore &&
                          i == _groupedCount(prov.notifications)) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(
                                color: AppColors.primary),
                          ),
                        );
                      }
                      return _buildGroupedItem(
                          ctx, i, prov.notifications, prov);
                    },
                  ),
                ),
    );
  }

  // Groups: Aujourd'hui / Cette semaine / Plus ancien
  int _groupedCount(List<NotificationModel> items) {
    // we render headers inline, so just return items.length + headers
    return items.length;
  }

  Widget _buildGroupedItem(
    BuildContext ctx,
    int i,
    List<NotificationModel> items,
    NotificationProvider prov,
  ) {
    final item = items[i];
    final now = DateTime.now();
    final itemDate = item.createdAt ?? item.sentAt ?? now;
    final diff = now.difference(itemDate);

    String? header;
    if (i == 0) {
      header = _groupHeader(diff);
    } else {
      final prevDate =
          items[i - 1].createdAt ?? items[i - 1].sentAt ?? now;
      final prevDiff = now.difference(prevDate);
      if (_groupHeader(diff) != _groupHeader(prevDiff)) {
        header = _groupHeader(diff);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md,
                AppSpacing.xs),
            child: Text(
              header,
              style: AppTextStyles.forLocale(
                ctx,
                size: 12,
                weight: FontWeight.w700,
                color: Colors.grey,
              ),
            ),
          ),
        _NotificationTile(
          notification: item,
          onTap: () async {
            await prov.markRead(item.id);
            if (ctx.mounted) {
              ctx.push(item.navigatePath);
            }
          },
        ),
      ],
    );
  }

  String _groupHeader(Duration diff) {
    if (diff.inDays == 0) {
      return 'notifications.group.today'.tr();
    }
    if (diff.inDays <= 7) {
      return 'notifications.group.this_week'.tr();
    }
    return 'notifications.group.older'.tr();
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.notification,
    required this.onTap,
  });
  final NotificationModel notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    final relTime = _relativeTime(
        notification.createdAt ?? notification.sentAt);

    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: unread
              ? AppColors.primary.withValues(alpha: 0.04)
              : Colors.transparent,
          border: Border(
            left: BorderSide(
              color: unread
                  ? AppColors.primary
                  : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: notification.typeColor
                    .withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                notification.typeIcon,
                color: notification.typeColor,
                size: 18,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 13,
                      weight: unread
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    notification.body,
                    style: const TextStyle(
                        fontSize: 12, color: Colors.grey),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    relTime,
                    style: TextStyle(
                      fontSize: 10,
                      color: unread
                          ? AppColors.primary
                          : Colors.grey.shade400,
                    ),
                  ),
                ],
              ),
            ),
            if (unread)
              Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.only(top: 4),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Il y a quelques secondes';
    if (diff.inHours < 1) return 'Il y a ${diff.inMinutes} min';
    if (diff.inDays < 1) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
    return DateFormat('dd MMM').format(dt);
  }
}
