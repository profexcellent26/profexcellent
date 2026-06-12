import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';

const double _kBreakpointDesktop = 1024;

/// Ready LMS–style shell for the Teacher Panel (`/prof/*`).
class ProfTeacherShellScreen extends StatefulWidget {
  const ProfTeacherShellScreen({super.key, required this.child});
  final Widget child;

  @override
  State<ProfTeacherShellScreen> createState() => _ProfTeacherShellScreenState();
}

class _ProfTeacherShellScreenState extends State<ProfTeacherShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _desktopCollapsed = false;
  String? _lastPath;

  // Expandable sections
  bool _coursesExpanded = false;
  bool _studentsExpanded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loc = GoRouterState.of(context).uri.path;
    if (_lastPath == loc) return;
    _lastPath = loc;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _coursesExpanded = loc.startsWith('/prof/seances') ||
            loc.startsWith('/prof/live') ||
            loc.startsWith('/prof/matieres');
        _studentsExpanded = loc.startsWith('/prof/etudiants') ||
            loc.startsWith('/prof/groupes');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = ProfUiColors.of(context);
    final location = GoRouterState.of(context).uri.path;
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final initials = _initialsFor(user?.name);
    final w = MediaQuery.sizeOf(context).width;
    final useDrawer = w <= _kBreakpointDesktop;
    final isDesktop = w > _kBreakpointDesktop;

    final navItems = _buildSidebarNav(
      context: context,
      location: location,
      narrow: isDesktop && _desktopCollapsed,
      coursesExpanded: _coursesExpanded,
      studentsExpanded: _studentsExpanded,
      onCoursesToggle: () =>
          setState(() => _coursesExpanded = !_coursesExpanded),
      onStudentsToggle: () =>
          setState(() => _studentsExpanded = !_studentsExpanded),
      onNavigate: useDrawer ? () => Navigator.of(context).maybePop() : null,
    );

    final topBar = _ProfTopBar(
      location: location,
      pageTitle: _shellTitleFor(location),
      onLeadingNavToggle: () {
        if (useDrawer) {
          _scaffoldKey.currentState?.openDrawer();
        } else {
          setState(() => _desktopCollapsed = !_desktopCollapsed);
        }
      },
      leadingNavIcon: useDrawer
          ? Icons.menu_rounded
          : (_desktopCollapsed ? Icons.menu_open_rounded : Icons.menu_rounded),
      useDrawerNav: useDrawer,
      userName: user?.name ?? 'Enseignant',
      initials: initials,
      avatarUrl: user?.avatar,
      onLogout: () async {
        await auth.logout();
        if (context.mounted) context.go('/login');
      },
    );

    final content = _ProfContentChrome(child: widget.child);

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        topBar,
        Expanded(child: content),
      ],
    );

    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Theme(
        data: profUiThemeOverlay(context),
        child: isDesktop
            ? AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOut,
                color: colors.contentBg,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _DesktopSidebar(
                      collapsed: _desktopCollapsed,
                      navItems: navItems,
                    ),
                    Expanded(child: body),
                  ],
                ),
              )
            : Scaffold(
                key: _scaffoldKey,
                backgroundColor: colors.contentBg,
                drawer: Drawer(
                  width: ProfUiColors.sidebarWidth,
                  child: Material(
                    color: colors.sidebarBg,
                    child: _DrawerSidebar(navItems: navItems),
                  ),
                ),
                body: body,
              ),
      ),
    );
  }
}

// ─── Sidebar chrome ──────────────────────────────────────────────────

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({required this.collapsed, required this.navItems});
  final bool collapsed;
  final List<Widget> navItems;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final width = collapsed ? 72.0 : ProfUiColors.sidebarWidth;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: width,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        color: c.sidebarBg,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(right: BorderSide(color: c.sidebarBorder)),
          ),
          child: ClipRect(
            child: _SidebarScaffold(collapsed: collapsed, navItems: navItems),
          ),
        ),
      ),
    );
  }
}

class _DrawerSidebar extends StatelessWidget {
  const _DrawerSidebar({required this.navItems});
  final List<Widget> navItems;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: _SidebarScaffold(collapsed: false, navItems: navItems),
      );
}

class _SidebarScaffold extends StatelessWidget {
  const _SidebarScaffold({required this.collapsed, required this.navItems});
  final bool collapsed;
  final List<Widget> navItems;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final initials = _initialsFor(user?.name);

    return DefaultTextStyle.merge(
      style: const TextStyle(
        decoration: TextDecoration.none,
        decorationColor: Color(0x00000000),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LogoRow(collapsed: collapsed),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: navItems,
            ),
          ),
          Divider(height: 1, color: c.sidebarBorder),
          _SidebarUserFooter(
            collapsed: collapsed,
            name: user?.name ?? 'Enseignant',
            initials: initials,
            avatarUrl: user?.avatar,
            onSettings: () => context.go('/prof/parametres'),
            onLogout: () async {
              await auth.logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
    );
  }
}

class _LogoRow extends StatelessWidget {
  const _LogoRow({required this.collapsed});
  final bool collapsed;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return Container(
      height: 64,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.sidebarBorder)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: ProfUiSpacing.md),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ProfUiRadius.md),
            child: Image.asset(
              'assets/logo/logo_pe.jpg',
              width: 32,
              height: 32,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              errorBuilder: (_, __, ___) => Container(
                width: 32,
                height: 32,
                color: ProfUiColors.secondary,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.school_rounded,
                  size: 20,
                  color: Color(0xFFFFFFFF),
                ),
              ),
            ),
          ),
          if (!collapsed) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'ProfExcellent',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFFFFFFF),
                      letterSpacing: -0.2,
                      decoration: TextDecoration.none,
                      decorationColor: Color(0x00000000),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Espace Enseignant',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      color: c.sidebarItemIcon,
                      decoration: TextDecoration.none,
                      decorationColor: const Color(0x00000000),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarUserFooter extends StatelessWidget {
  const _SidebarUserFooter({
    required this.collapsed,
    required this.name,
    required this.initials,
    this.avatarUrl,
    required this.onSettings,
    required this.onLogout,
  });
  final bool collapsed;
  final String name;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onSettings;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    if (collapsed) {
      return SizedBox(
        height: 80,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProfAvatar(
              imageUrl: avatarUrl,
              initials: initials,
              size: ProfAvatarSize.small,
            ),
            IconButton(
              tooltip: 'Paramètres',
              onPressed: onSettings,
              icon: Icon(Icons.settings_outlined, color: c.sidebarItemIcon),
            ),
            IconButton(
              tooltip: 'Déconnexion',
              onPressed: onLogout,
              icon: Icon(Icons.logout, color: c.sidebarItemIcon),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      height: 64,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: c.userCardBg,
          border: Border(top: BorderSide(color: c.userCardBorder)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Row(
          children: [
            ProfAvatar(
              imageUrl: avatarUrl,
              initials: initials,
              size: ProfAvatarSize.small,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textPrimary,
                      decoration: TextDecoration.none,
                      decorationColor: const Color(0x00000000),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: c.tableRowHover,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'Enseignant',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: c.textSecondary,
                        decoration: TextDecoration.none,
                        decorationColor: const Color(0x00000000),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Paramètres',
                  onPressed: onSettings,
                  icon:
                      Icon(Icons.settings_outlined, color: c.sidebarItemIcon),
                ),
                IconButton(
                  tooltip: 'Déconnexion',
                  onPressed: onLogout,
                  icon: Icon(Icons.logout, color: c.sidebarItemIcon),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Nav builder ────────────────────────────────────────────────────

List<Widget> _buildSidebarNav({
  required BuildContext context,
  required String location,
  required bool narrow,
  required bool coursesExpanded,
  required bool studentsExpanded,
  required VoidCallback onCoursesToggle,
  required VoidCallback onStudentsToggle,
  VoidCallback? onNavigate,
}) {
  void go(String path) {
    context.go(path);
    onNavigate?.call();
  }

  Widget sectionLabel(String label) {
    final c = ProfUiColors.of(context);
    if (narrow) return const SizedBox(height: ProfUiSpacing.sm);
    return Padding(
      padding: const EdgeInsets.only(
          left: ProfUiSpacing.md, top: 20, bottom: ProfUiSpacing.sm),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          letterSpacing: 1.5,
          color: c.sidebarSectionLabel,
          decoration: TextDecoration.none,
          decorationColor: const Color(0x00000000),
        ),
      ),
    );
  }

  final loc = location;

  return [
    // ── Tableau de bord ──────────────────────────────────────────────────
    sectionLabel('TABLEAU DE BORD'),
    _NavTile(
      narrow: narrow,
      icon: Icons.home_outlined,
      label: 'Tableau de bord',
      selected: loc == '/prof/dashboard',
      onTap: () => go('/prof/dashboard'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.desktop_windows_outlined,
      label: 'Vue Web',
      selected: loc == '/prof/web',
      onTap: () => go('/prof/web'),
    ),
    // ── Gestion des étudiants ────────────────────────────────────────────
    sectionLabel('ÉTUDIANTS & GROUPES'),
    _ExpandableNavTile(
      narrow: narrow,
      icon: Icons.school_outlined,
      label: 'Étudiants',
      selected: loc.startsWith('/prof/etudiants') ||
          loc.startsWith('/prof/groupes'),
      expanded: studentsExpanded,
      onToggle: onStudentsToggle,
      children: [
        _ChildNavTile(
          icon: Icons.people_outline,
          label: 'Mes étudiants',
          selected:
              loc.startsWith('/prof/etudiants') && !loc.contains('/prof/etudiants/new') || false,
          onTap: () => go('/prof/etudiants'),
        ),
        _ChildNavTile(
          icon: Icons.person_add_outlined,
          label: 'Ajouter étudiant',
          selected: loc == '/prof/etudiants/new',
          onTap: () => go('/prof/etudiants/new'),
        ),
        _ChildNavTile(
          icon: Icons.groups_outlined,
          label: 'Groupes',
          selected: loc.startsWith('/prof/groupes'),
          onTap: () => go('/prof/groupes'),
        ),
      ],
    ),
    // ── Cours & Matières ─────────────────────────────────────────────────
    sectionLabel('COURS & MATIÈRES'),
    _NavTile(
      narrow: narrow,
      icon: Icons.menu_book_outlined,
      label: 'Matières',
      selected: loc.startsWith('/prof/matieres'),
      onTap: () => go('/prof/matieres'),
    ),
    _ExpandableNavTile(
      narrow: narrow,
      icon: Icons.calendar_today_outlined,
      label: 'Séances',
      selected: loc.startsWith('/prof/seances') || loc.startsWith('/prof/live'),
      expanded: coursesExpanded,
      onToggle: onCoursesToggle,
      children: [
        _ChildNavTile(
          icon: Icons.list_alt_outlined,
          label: 'Mes séances',
          selected: loc.startsWith('/prof/seances') &&
              !loc.contains('/new'),
          onTap: () => go('/prof/seances'),
        ),
        _ChildNavTile(
          icon: Icons.add_circle_outline,
          label: 'Planifier séance',
          selected: loc == '/prof/seances/new',
          onTap: () => go('/prof/seances/new'),
        ),
        _ChildNavTile(
          icon: Icons.podcasts_outlined,
          label: 'Cours en ligne',
          selected: loc.startsWith('/prof/live'),
          onTap: () => go('/prof/live'),
        ),
      ],
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.calendar_month_outlined,
      label: 'Emploi du temps',
      selected: loc.startsWith('/prof/emploi-du-temps'),
      onTap: () => go('/prof/emploi-du-temps'),
    ),
    // ── Évaluations ──────────────────────────────────────────────────────
    sectionLabel('ÉVALUATIONS'),
    _NavTile(
      narrow: narrow,
      icon: Icons.edit_note_outlined,
      label: 'Examens',
      selected: loc.startsWith('/prof/exams'),
      onTap: () => go('/prof/exams'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.fact_check_outlined,
      label: 'Présences',
      selected: loc.startsWith('/prof/presences'),
      onTap: () => go('/prof/presences'),
    ),
    // ── Suivi ────────────────────────────────────────────────────────────
    sectionLabel('SUIVI & RAPPORTS'),
    _NavTile(
      narrow: narrow,
      icon: Icons.bar_chart_outlined,
      label: 'Rapports étudiants',
      selected: loc.startsWith('/prof/rapports'),
      onTap: () => go('/prof/rapports'),
    ),
    // ── Finances ─────────────────────────────────────────────────────────
    sectionLabel('FINANCES'),
    _NavTile(
      narrow: narrow,
      icon: Icons.account_balance_wallet_outlined,
      label: 'Finances',
      selected: loc.startsWith('/prof/finance'),
      onTap: () => go('/prof/finance'),
    ),
    // ── Paramètres ───────────────────────────────────────────────────────
    sectionLabel('PARAMÈTRES'),
    _NavTile(
      narrow: narrow,
      icon: Icons.manage_accounts_outlined,
      label: 'Mon profil',
      selected: loc.startsWith('/prof/parametres'),
      onTap: () => go('/prof/parametres'),
    ),
    const SizedBox(height: ProfUiSpacing.md),
  ];
}

// ─── Nav tile widgets ────────────────────────────────────────────────

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.narrow,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final bool narrow;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final bg = widget.selected
        ? c.sidebarActiveBg
        : (_hover ? const Color(0x1AFFFFFF) : const Color(0x00000000));
    final textC = widget.selected ? c.sidebarActive : c.sidebarItemText;
    final iconC =
        widget.selected ? const Color(0xFFFFFFFF) : c.sidebarItemIcon;

    if (widget.narrow) {
      return Tooltip(
        message: widget.label,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(ProfUiRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(ProfUiRadius.md),
              onTap: widget.onTap,
              child: SizedBox(
                height: ProfUiColors.sidebarItemHeight,
                child: Icon(widget.icon, size: 20, color: iconC),
              ),
            ),
          ),
        ),
      );
    }

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(ProfUiRadius.md),
          ),
          child: Material(
            color: const Color(0x00000000),
            child: InkWell(
              borderRadius: BorderRadius.circular(ProfUiRadius.md),
              onTap: widget.onTap,
              hoverColor: const Color(0x1AFFFFFF),
              child: SizedBox(
                height: ProfUiColors.sidebarItemHeight,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
                  child: Row(
                    children: [
                      Icon(widget.icon, size: 20, color: iconC),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: widget.selected
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: textC,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandableNavTile extends StatelessWidget {
  const _ExpandableNavTile({
    required this.narrow,
    required this.icon,
    required this.label,
    required this.selected,
    required this.expanded,
    required this.onToggle,
    required this.children,
  });
  final bool narrow;
  final IconData icon;
  final String label;
  final bool selected;
  final bool expanded;
  final VoidCallback onToggle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (narrow) {
      return _NavTile(
        narrow: true,
        icon: icon,
        label: label,
        selected: selected,
        onTap: onToggle,
      );
    }
    final c = ProfUiColors.of(context);
    final textC = selected ? c.sidebarActive : c.sidebarItemText;
    final iconC =
        selected ? const Color(0xFFFFFFFF) : c.sidebarItemIcon;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Material(
            color: selected ? c.sidebarActiveBg : const Color(0x00000000),
            borderRadius: BorderRadius.circular(ProfUiRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(ProfUiRadius.md),
              onTap: onToggle,
              hoverColor: const Color(0x1AFFFFFF),
              child: SizedBox(
                height: ProfUiColors.sidebarItemHeight,
                child: Padding(
                  padding:
                      const EdgeInsetsDirectional.only(start: 12, end: 4),
                  child: Row(
                    children: [
                      Icon(icon, size: 20, color: iconC),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: textC,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      AnimatedRotation(
                        turns: expanded ? 0.25 : 0,
                        duration: const Duration(milliseconds: 200),
                        child:
                            Icon(Icons.chevron_right, color: iconC, size: 20),
                      ),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsetsDirectional.only(start: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
          crossFadeState:
              expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 200),
        ),
      ],
    );
  }
}

class _ChildNavTile extends StatelessWidget {
  const _ChildNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final textC = selected ? c.sidebarActive : c.sidebarItemText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? c.sidebarActiveBg : const Color(0x00000000),
        borderRadius: BorderRadius.circular(ProfUiRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(ProfUiRadius.md),
          onTap: onTap,
          hoverColor: const Color(0x1AFFFFFF),
          child: Container(
            height: 40,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            child: Row(
              children: [
                Icon(icon, size: 18, color: textC),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.w500,
                      color: textC,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Top bar ─────────────────────────────────────────────────────────

class _ProfTopBar extends StatelessWidget {
  const _ProfTopBar({
    required this.location,
    required this.pageTitle,
    required this.onLeadingNavToggle,
    required this.leadingNavIcon,
    required this.useDrawerNav,
    required this.userName,
    required this.initials,
    this.avatarUrl,
    required this.onLogout,
  });
  final String location;
  final String pageTitle;
  final VoidCallback onLeadingNavToggle;
  final IconData leadingNavIcon;
  final bool useDrawerNav;
  final String userName;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final isWelcome = location == '/prof/dashboard';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      height: ProfUiColors.topBarHeight,
      decoration: BoxDecoration(
        color: c.topBarBg,
        border: Border(bottom: BorderSide(color: c.borderColor)),
        boxShadow: ProfUiShadows.topBar,
      ),
      padding:
          const EdgeInsets.symmetric(horizontal: ProfUiLayout.pageGutter),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            // Menu toggle
            _TopBarIconButton(
              icon: leadingNavIcon,
              tooltip: useDrawerNav ? 'Menu' : 'Réduire le menu',
              onTap: onLeadingNavToggle,
            ),
            const SizedBox(width: 12),
            // Title
            Expanded(
              child: isWelcome
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Bonjour, $userName 👋',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            height: 1.15,
                            color: c.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Bienvenue dans votre espace enseignant',
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    )
                  : Text(
                      pageTitle,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.35,
                        color: c.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
            ),
            // Notifications
            _TopBarIconButton(
              icon: Icons.notifications_outlined,
              tooltip: 'Notifications',
              onTap: () => context.push('/notifications'),
            ),
            const SizedBox(width: ProfUiSpacing.sm),
            // Theme toggle
            _ThemeToggleButton(),
            const SizedBox(width: ProfUiSpacing.sm),
            // User menu
            _UserMenuButton(
              userName: userName,
              initials: initials,
              avatarUrl: avatarUrl,
              onProfile: () => context.go('/prof/parametres'),
              onLogout: onLogout,
            ),
            const SizedBox(width: ProfUiSpacing.xs),
          ],
        ),
      ),
    );
  }
}

class _TopBarIconButton extends StatefulWidget {
  const _TopBarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  State<_TopBarIconButton> createState() => _TopBarIconButtonState();
}

class _TopBarIconButtonState extends State<_TopBarIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: _hover ? c.tableRowHover : c.cardBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _hover
                  ? ProfUiColors.primary.withValues(alpha: 0.3)
                  : c.borderColor.withValues(alpha: 0.7),
            ),
          ),
          child: Material(
            color: const Color(0x00000000),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: widget.onTap,
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: Icon(widget.icon, size: 22, color: c.textSecondary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return Consumer<AdminThemeProvider>(
      builder: (context, provider, _) {
        final isDark = provider.mode == ThemeMode.dark;
        final isSystem = provider.mode == ThemeMode.system;
        return Material(
          color: const Color(0x00000000),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: provider.toggle,
            child: Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: c.borderColor),
                color: c.cardBg,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale:
                        Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                    child: child,
                  ),
                ),
                child: isSystem
                    ? const Icon(Icons.brightness_auto_rounded,
                        key: ValueKey('system'),
                        color: Color(0xFF6B7280),
                        size: 22)
                    : isDark
                        ? const Icon(Icons.light_mode_rounded,
                            key: ValueKey('light'),
                            color: Color(0xFFF59E0B),
                            size: 22)
                        : const Icon(Icons.dark_mode_rounded,
                            key: ValueKey('dark'),
                            color: Color(0xFF6B7280),
                            size: 22),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _UserMenuButton extends StatelessWidget {
  const _UserMenuButton({
    required this.userName,
    required this.initials,
    this.avatarUrl,
    required this.onProfile,
    required this.onLogout,
  });
  final String userName;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onProfile;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return PopupMenuButton<String>(
      offset: const Offset(0, 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _TopBarAvatar(avatarUrl: avatarUrl, initials: initials),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  userName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: c.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Enseignant',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
            Icon(Icons.arrow_drop_down, color: c.textSecondary, size: 22),
          ],
        ),
      ),
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: 'profile',
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.manage_accounts_outlined, size: 20),
            title: const Text('Mon profil'),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.logout, size: 20, color: Color(0xFFB91C1C)),
            title: const Text('Déconnexion'),
          ),
        ),
      ],
      onSelected: (v) {
        if (v == 'profile') onProfile();
        if (v == 'logout') onLogout();
      },
    );
  }
}

class _TopBarAvatar extends StatelessWidget {
  const _TopBarAvatar({this.avatarUrl, required this.initials});
  final String? avatarUrl;
  final String initials;

  @override
  Widget build(BuildContext context) {
    const size = 36.0;
    if (avatarUrl != null && avatarUrl!.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: avatarUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          placeholder: (_, __) => _fallback(size),
          errorWidget: (_, __, ___) => _fallback(size),
        ),
      );
    }
    return _fallback(size);
  }

  Widget _fallback(double size) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: ProfUiColors.secondary,
          shape: BoxShape.circle,
        ),
        child: Text(
          initials.isEmpty ? '?' : initials,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFFFFFFFF),
          ),
        ),
      );
}

// ─── Content chrome ──────────────────────────────────────────────────

class _ProfContentChrome extends StatelessWidget {
  const _ProfContentChrome({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          color: c.contentBg,
          child: Material(
            type: MaterialType.transparency,
            child: profUiContentBackground(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: constraints.maxWidth,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: ProfUiLayout.pagePadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [Expanded(child: child)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────

String _initialsFor(String? name) {
  if (name == null || name.isEmpty) return '?';
  return name
      .trim()
      .split(RegExp(r'\s+'))
      .map((e) => e.isNotEmpty ? e[0] : '')
      .take(2)
      .join()
      .toUpperCase();
}

String _shellTitleFor(String loc) {
  if (loc == '/prof/dashboard') return 'Tableau de bord';
  if (loc == '/prof/web') return 'Vue Web';
  if (loc.startsWith('/prof/etudiants/new')) return 'Ajouter un étudiant';
  if (loc.contains('/prof/etudiants/') && loc.endsWith('/edit')) {
    return 'Modifier étudiant';
  }
  if (loc.startsWith('/prof/etudiants')) return 'Mes étudiants';
  if (loc.startsWith('/prof/groupes/new')) return 'Créer un groupe';
  if (loc.startsWith('/prof/groupes')) return 'Groupes';
  if (loc.startsWith('/prof/matieres')) return 'Matières';
  if (loc.startsWith('/prof/seances/new')) return 'Planifier une séance';
  if (loc.startsWith('/prof/seances')) return 'Mes séances';
  if (loc.startsWith('/prof/live')) return 'Cours en ligne';
  if (loc.startsWith('/prof/exams/new')) return 'Créer un examen';
  if (loc.startsWith('/prof/exams')) return 'Examens';
  if (loc.startsWith('/prof/presences')) return 'Présences';
  if (loc.startsWith('/prof/rapports')) return 'Rapports';
  if (loc.startsWith('/prof/emploi-du-temps')) return 'Emploi du temps';
  if (loc.startsWith('/prof/finance')) return 'Finances';
  if (loc.startsWith('/prof/parametres')) return 'Mon profil';
  return 'Espace Enseignant';
}
