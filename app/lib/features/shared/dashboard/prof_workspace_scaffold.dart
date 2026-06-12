import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/theme/admin_lms_theme.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/admin/super_admin/widgets/super_admin_ready_sidebar.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_shell_screen.dart';

/// Coque partagée : AppBar, Drawer, et/ou barre latérale fixe (super-admin type Ready LMS).
class ProfWorkspaceScaffold extends StatelessWidget {
  const ProfWorkspaceScaffold({
    super.key,
    required this.child,
    required this.roleKey,
    required this.paths,
    required this.navKeys,
    required this.icons,
    this.drawerMiddleTiles,
    this.useReadyLmsAdminLayout = false,
  });

  final Widget child;
  final String roleKey;
  final List<String> paths;
  final List<String> navKeys;
  final List<IconData> icons;
  final List<Widget>? drawerMiddleTiles;

  /// Super-admin : menu latéral fixe (grand écran) comme Ready LMS, sans barre du bas.
  final bool useReadyLmsAdminLayout;

  int _selectedIndex(String location) {
    for (var i = 0; i < paths.length; i++) {
      if (location == paths[i] || location.startsWith('${paths[i]}/')) {
        return i;
      }
    }
    return 0;
  }

  List<Widget> _trailingActions(
    BuildContext context,
    AuthProvider auth,
    int unreadChat,
    int unreadNotif,
    String initials,
  ) {
    final user = auth.user;
    return [
      _BadgeIcon(
        icon: Icons.chat_bubble_outline,
        count: unreadChat,
        onTap: () => context.push('/chat'),
      ),
      _BadgeIcon(
        icon: Icons.notifications_outlined,
        count: unreadNotif,
        onTap: () => context.push('/notifications'),
      ),
      Padding(
        padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
        child: ProfAvatar(
          imageUrl: user?.avatar,
          initials: initials,
          size: ProfAvatarSize.small,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final idx = _selectedIndex(location);
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final initials = user == null || user.name.isEmpty
        ? '?'
        : user.name
            .trim()
            .split(RegExp(r'\s+'))
            .map((e) => e.isNotEmpty ? e[0] : '')
            .take(2)
            .join()
            .toUpperCase();

    final notifProv = context.watch<NotificationProvider>();
    final chatProv = context.watch<ChatProvider>();
    final unreadNotif = notifProv.unreadCount;
    final unreadChat = chatProv.totalUnread;

    final actions = _trailingActions(context, auth, unreadChat, unreadNotif, initials);

    if (roleKey == 'school_admin' && location.startsWith('/admin/')) {
      return AdminShellScreen(child: child);
    }

    final readyLms = useReadyLmsAdminLayout && roleKey == 'super_admin';

    if (readyLms) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          if (wide) {
            return Theme(
              data: adminLmsThemeOverride(context),
              child: Scaffold(
                backgroundColor: AdminLmsColors.contentBg,
                body: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SuperAdminReadySidebar(
                      location: location,
                      embedded: true,
                      onBeforeNavigate: () {},
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Material(
                            elevation: 1,
                            shadowColor: Colors.black26,
                            color: Theme.of(context).colorScheme.surface,
                            child: SizedBox(
                              height: kToolbarHeight,
                              child: Row(
                                children: [
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'app.name'.tr(),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                    ),
                                  ),
                                  ...actions,
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: adminLmsContentScaffold(child: child),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return Theme(
            data: adminLmsThemeOverride(context),
            child: Scaffold(
              backgroundColor: AdminLmsColors.contentBg,
              appBar: AppBar(
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.school_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text('app.name'.tr()),
                  ],
                ),
                actions: actions,
              ),
              drawer: Drawer(
                child: SuperAdminReadySidebar(
                  location: location,
                  embedded: false,
                  onBeforeNavigate: () => Navigator.of(context).pop(),
                ),
              ),
              body: adminLmsContentScaffold(child: child),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.school_outlined, color: AppColors.primary),
            const SizedBox(width: AppSpacing.xs),
            Text('app.name'.tr()),
          ],
        ),
        actions: actions,
      ),
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text(
                'dashboard.shell_title'.tr(namedArgs: {'role': 'roles.$roleKey'.tr()}),
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 18,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (drawerMiddleTiles != null) ...drawerMiddleTiles!,
              const Divider(),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: Text('notifications.title'.tr()),
                trailing: unreadNotif > 0
                    ? _Badge(count: unreadNotif)
                    : null,
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/notifications');
                },
              ),
              ListTile(
                leading: const Icon(Icons.campaign_outlined),
                title: Text('announcements.title'.tr()),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/announcements');
                },
              ),
              ListTile(
                leading: const Icon(Icons.tune_outlined),
                title: Text('notification_prefs.title'.tr()),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/notification-preferences');
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.settings_outlined),
                title: Text('nav.settings'.tr()),
                onTap: () {
                  Navigator.of(context).pop();
                },
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: Text('auth.logout'.tr()),
                onTap: () async {
                  Navigator.of(context).pop();
                  await auth.logout();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
              ),
            ],
          ),
        ),
      ),
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx.clamp(0, paths.length - 1),
        onDestinationSelected: (i) => context.go(paths[i]),
        destinations: [
          for (var i = 0; i < paths.length; i++)
            NavigationDestination(
              icon: Icon(icons[i]),
              label: navKeys[i].tr(),
            ),
        ],
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({
    required this.icon,
    required this.count,
    required this.onTap,
  });
  final IconData icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(icon),
          if (count > 0)
            PositionedDirectional(
              top: -4,
              end: -4,
              child: _Badge(count: count),
            ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          const BoxConstraints(minWidth: 16, minHeight: 16),
      padding: const EdgeInsets.all(2),
      decoration: const BoxDecoration(
        color: AppColors.error,
        shape: BoxShape.circle,
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
