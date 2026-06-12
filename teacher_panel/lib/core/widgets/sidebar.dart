import 'package:flutter/material.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../features/auth/auth_controller.dart';
import '../constants/app_colors.dart';
import '../theme/app_theme.dart';
import 'avatar_initials.dart';
import 'profexcellent_logo.dart';

enum NavSectionId { main, manage, settings }

class SidebarSectionDef {
  const SidebarSectionDef(this.id, this.items);
  final NavSectionId id;
  final List<SidebarNavItem> items;
}

class SidebarNavItem {
  const SidebarNavItem({required this.path, required this.icon});
  final String path;
  final IconData icon;
}

/// Layout-only nav definition; labels come from [AppLocalizations].
const teacherNavLayout = <SidebarSectionDef>[
  SidebarSectionDef(NavSectionId.main, [
    SidebarNavItem(path: '/dashboard', icon: Icons.dashboard_outlined),
    SidebarNavItem(path: '/groups', icon: Icons.groups_outlined),
    SidebarNavItem(path: '/students', icon: Icons.school_outlined),
    SidebarNavItem(path: '/courses', icon: Icons.collections_bookmark_outlined),
    SidebarNavItem(path: '/lessons', icon: Icons.menu_book_outlined),
    SidebarNavItem(path: '/live', icon: Icons.videocam_outlined),
  ]),
  SidebarSectionDef(NavSectionId.manage, [
    SidebarNavItem(path: '/attendance', icon: Icons.event_available_outlined),
    SidebarNavItem(path: '/grades', icon: Icons.grading_outlined),
    SidebarNavItem(path: '/homework', icon: Icons.assignment_outlined),
    SidebarNavItem(path: '/salaries', icon: Icons.payments_outlined),
    SidebarNavItem(path: '/messages', icon: Icons.chat_outlined),
  ]),
  SidebarSectionDef(NavSectionId.settings, [
    SidebarNavItem(path: '/settings', icon: Icons.settings_outlined),
  ]),
];

String sidebarItemLabel(AppLocalizations l, String path) {
  switch (path) {
    case '/dashboard':
      return l.dashboard;
    case '/groups':
      return l.my_groups;
    case '/students':
      return l.students;
    case '/courses':
      return l.courses;
    case '/lessons':
      return l.lessons;
    case '/live':
      return l.live_classes;
    case '/attendance':
      return l.attendance;
    case '/grades':
      return l.grades;
    case '/homework':
      return l.homework;
    case '/salaries':
      return l.salaries;
    case '/messages':
      return l.messages;
    case '/settings':
      return l.settings;
    default:
      return l.app_brand;
  }
}

String sidebarSectionLabel(AppLocalizations l, NavSectionId id) {
  switch (id) {
    case NavSectionId.main:
      return l.nav_section_main;
    case NavSectionId.manage:
      return l.nav_section_manage;
    case NavSectionId.settings:
      return l.nav_section_settings;
  }
}

class Sidebar extends StatelessWidget {
  const Sidebar({super.key, this.collapsed = false});

  final bool collapsed;

  String _activePath(BuildContext context) {
    return GoRouterState.of(context).uri.path;
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = _activePath(context);

    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(right: BorderSide(color: AppColors.border)),
        ),
        child: Column(
          children: [
            _BrandHeader(collapsed: collapsed),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  for (final section in teacherNavLayout)
                    _SidebarSection(section: section, currentPath: currentPath, collapsed: collapsed),
                ],
              ),
            ),
            const Divider(height: 1),
            _ProfileFooter(collapsed: collapsed),
          ],
        ),
      ),
    );
  }
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: EdgeInsets.fromLTRB(collapsed ? 10 : 16, 18, collapsed ? 10 : 16, 16),
      child: collapsed
          ? const Center(child: ProfExcellentLogo(size: 32))
          : Row(
              children: [
                const ProfExcellentLogo(size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.app_brand,
                        style: AppTextStyles.body(context).copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      Text(l.teacher_panel_label, style: AppTextStyles.muted(context)),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _SidebarSection extends StatelessWidget {
  const _SidebarSection({required this.section, required this.currentPath, required this.collapsed});

  final SidebarSectionDef section;
  final String currentPath;
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!collapsed)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 6),
              child: Text(
                sidebarSectionLabel(l, section.id).toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          for (final item in section.items)
            _SidebarItem(
              path: item.path,
              icon: item.icon,
              label: sidebarItemLabel(l, item.path),
              active: currentPath.startsWith(item.path),
              collapsed: collapsed,
            ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.path,
    required this.icon,
    required this.label,
    required this.active,
    required this.collapsed,
  });

  final String path;
  final IconData icon;
  final String label;
  final bool active;
  final bool collapsed;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final collapsed = widget.collapsed;
    final color = active ? AppColors.primary : AppColors.textSecondary;
    final bg = active
        ? AppColors.primarySoft
        : _hover
            ? AppColors.hover
            : Colors.transparent;

    final tile = MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => context.go(widget.path),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 6 : 10, vertical: 9),
          margin: EdgeInsets.symmetric(horizontal: collapsed ? 6 : 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 16, color: color),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.label,
                    style: AppTextStyles.navLabel(context).copyWith(color: color),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (collapsed) {
      return Tooltip(message: widget.label, child: tile);
    }
    return tile;
  }
}

class _ProfileFooter extends StatelessWidget {
  const _ProfileFooter({required this.collapsed});

  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final auth = context.watch<AuthController>();
    final name = (auth.displayName?.trim().isNotEmpty == true) ? auth.displayName!.trim() : 'Teacher';

    if (collapsed) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Center(
          child: Tooltip(
            message: l.logout,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () async {
                await context.read<AuthController>().logout();
                if (context.mounted) context.go('/login');
              },
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: AvatarInitials(name: name, size: 34, tintKey: name),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 14),
      child: Row(
        children: [
          AvatarInitials(name: name, size: 34, tintKey: name),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name,
                  style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  l.teacher_role,
                  style: AppTextStyles.muted(context),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l.logout,
            iconSize: 16,
            color: AppColors.textSecondary,
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthController>().logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}
