import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_page_reload.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_shell_chrome.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/chat/providers/chat_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/notification_v2_provider.dart';

const double _kBreakpointDesktop = 1024;

/// Ready LMS–style shell for centre admin (`/admin/*`).
class AdminShellScreen extends StatefulWidget {
  const AdminShellScreen({super.key, required this.child});

  final Widget child;

  @override
  State<AdminShellScreen> createState() => _AdminShellScreenState();
}

class _AdminShellScreenState extends State<AdminShellScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  bool _desktopCollapsed = false;
  bool _coursesExpanded = false;
  bool _etudiantsExpanded = false;
  String? _lastPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        context.read<NotificationV2Provider>().load();
      } catch (_) {}
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loc = GoRouterState.of(context).uri.path;
    if (_lastPath == loc) return;
    _lastPath = loc;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _coursesExpanded = loc.startsWith('/admin/formations') ||
            loc.startsWith('/admin/cours') ||
            loc.startsWith('/admin/live-courses');
        _etudiantsExpanded = loc.startsWith('/admin/etudiants');
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AdminUiColors.of(context);
    final location = GoRouterState.of(context).uri.path;

    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final initials = _initialsFor(user?.name);
    final w = MediaQuery.sizeOf(context).width;
    final useDrawer = w <= _kBreakpointDesktop;
    final isDesktop = w > _kBreakpointDesktop;

    final chatProv = context.watch<ChatProvider>();
    final unreadChat = chatProv.totalUnread;
    final notifProv = context.watch<NotificationV2Provider>();
    final unreadNotif =
        notifProv.items.where((e) => (e['lu'] ?? 0) == 0).length;

    final navItems = _buildAdminSidebarNav(
      context: context,
      location: location,
      narrow: isDesktop && _desktopCollapsed,
      coursesExpanded: _coursesExpanded,
      etudiantsExpanded: _etudiantsExpanded,
      onCoursesToggle: () =>
          setState(() => _coursesExpanded = !_coursesExpanded),
      onEtudiantsToggle: () =>
          setState(() => _etudiantsExpanded = !_etudiantsExpanded),
      onNavigate: useDrawer ? () => Navigator.of(context).maybePop() : null,
    );

    final topBar = _AdminTopBar(
      location: location,
      pageTitle: _shellTitleKey(location).tr(),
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
      unreadChat: unreadChat,
      unreadNotif: unreadNotif,
      onRefreshPage: () {
        if (kIsWeb) {
          reloadAdminWebPage();
        } else {
          final path = GoRouterState.of(context).uri.path;
          context.go(path);
        }
      },
      userName: user?.name ?? 'admin_ui.shell.user'.tr(),
      initials: initials,
      avatarUrl: user?.avatar,
      onLogout: () async {
        await auth.logout();
        if (context.mounted) context.go('/login');
      },
    );

    final content = _AdminContentChrome(
      location: location,
      child: widget.child,
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        topBar,
        Expanded(child: content),
      ],
    );

    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: AdminShellChrome(
        child: Theme(
          data: adminUiThemeOverlay(context),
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
                    width: AdminUiColors.sidebarWidth,
                    child: Material(
                      color: colors.sidebarBg,
                      child: _DrawerSidebar(navItems: navItems),
                    ),
                  ),
                  floatingActionButton: null,
                  body: body,
                ),
        ),
      ),
    );
  }
}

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

/// Localized title key for the top bar (must exist under [admin_ui.shell]).
String _shellTitleKey(String loc) {
  if (loc == '/admin/dashboard') return 'admin_ui.shell.dashboard';
  if (loc.startsWith('/admin/rappels/historique')) {
    return 'admin_ui.shell.rappels';
  }
  if (loc.startsWith('/admin/etudiants/partis')) {
    return 'admin_ui.shell.etudiants_partis';
  }
  if (loc.startsWith('/admin/etudiants/presences')) {
    return 'admin_ui.shell.etudiants_presence';
  }
  if (loc.contains('/admin/etudiants/new')) {
    return 'admin_ui.shell.etudiant_new';
  }
  if (loc.contains('/admin/etudiants/') && loc.endsWith('/edit')) {
    return 'admin_ui.shell.etudiant_edit';
  }
  if (_singleSegmentAfter(loc, 'etudiants')) {
    return 'admin_ui.shell.etudiant_detail';
  }
  if (loc.startsWith('/admin/etudiants')) return 'admin_ui.shell.etudiants';

  if (loc.contains('/admin/enseignants/new')) {
    return 'admin_ui.shell.enseignant_new';
  }
  if (_singleSegmentAfter(loc, 'enseignants')) {
    return 'admin_ui.shell.enseignant_detail';
  }
  if (loc.startsWith('/admin/enseignants')) return 'admin_ui.shell.enseignants';

  if (loc.startsWith('/admin/niveaux-scolaires')) {
    return 'admin_ui.shell.niveaux_scolaires';
  }
  if (loc.startsWith('/admin/matieres/import')) {
    return 'matieres.import.title';
  }
  if (loc.startsWith('/admin/matieres')) {
    return 'admin_ui.shell.matieres_referentiel';
  }

  if (loc.contains('/admin/groupes/new')) return 'admin_ui.shell.groupe_new';
  if (loc.startsWith('/admin/groupes')) return 'admin_ui.shell.groupes';

  if (loc.contains('/admin/paiements')) {
    if (loc.endsWith('/new') || loc.contains('/new')) {
      return 'admin_ui.shell.paiement_etudiant';
    }
    return 'admin_ui.shell.paiements';
  }

  if (loc.startsWith('/admin/abonnements')) return 'admin_ui.shell.abonnements';
  if (loc.startsWith('/admin/frais')) return 'admin_ui.shell.frais';

  if (loc.contains('/admin/seances/new')) return 'admin_ui.shell.seance_new';
  if (loc.startsWith('/admin/seances')) return 'admin_ui.shell.seances';

  if (loc.startsWith('/admin/emploi-du-temps')) return 'admin_ui.shell.emploi';
  if (loc.contains('/admin/presences/') && loc.contains('marquer')) {
    return 'admin_ui.shell.presence_marquer';
  }
  if (loc.startsWith('/admin/presences/rapport')) {
    return 'admin_ui.shell.presence_rapport';
  }
  if (loc.startsWith('/admin/presences')) return 'admin_ui.shell.presences';

  if (loc.contains('/admin/depenses/new')) return 'admin_ui.shell.depense_new';
  if (loc.startsWith('/admin/depenses')) return 'admin_ui.shell.depenses';

  if (loc.startsWith('/admin/rapports')) return 'admin_ui.shell.rapports';

  if (loc.contains('/admin/formations/categories')) {
    if (loc.endsWith('/new') || loc.contains('/new')) {
      return 'admin_ui.shell.categorie_new';
    }
    if (loc.contains('/edit')) return 'admin_ui.shell.categorie_edit';
    return 'admin_ui.shell.categories';
  }
  if (loc.contains('/admin/cours/new')) return 'admin_ui.shell.cours_new';
  if (_singleSegmentAfter(loc, 'cours')) return 'admin_ui.shell.cours_edit';
  if (loc.startsWith('/admin/cours')) return 'admin_ui.shell.cours';
  if (loc.contains('/admin/formations/new')) {
    return 'admin_ui.shell.formation_new';
  }
  if (_singleSegmentAfter(loc, 'formations')) {
    return 'admin_ui.shell.formation_edit';
  }
  if (loc.startsWith('/admin/formations')) return 'admin_ui.shell.formations';

  if (loc.contains('/admin/live-courses/new')) return 'live.add';
  if (loc.contains('/admin/live-courses/') && loc.contains('edit')) {
    return 'live.edit';
  }
  if (loc.startsWith('/admin/live-courses')) return 'live.title';

  if (loc.contains('/admin/packs/new')) return 'admin_ui.shell.pack_new';
  if (loc.contains('/admin/packs/') && loc.endsWith('/edit')) {
    return 'admin_ui.shell.pack_edit';
  }
  if (_singleSegmentAfter(loc, 'packs')) return 'admin_ui.shell.pack_detail';
  if (loc.startsWith('/admin/packs')) return 'admin_ui.shell.plans_list';

  if (loc.startsWith('/admin/notifications')) {
    return 'admin_ui.shell.notifications';
  }

  if (loc.startsWith('/admin/support')) {
    return 'admin_ui.shell.support';
  }
  if (loc.startsWith('/admin/parametres/langues')) {
    return 'admin_ui.shell.languages';
  }
  if (loc.startsWith('/admin/parametres/app')) {
    return 'admin_ui.shell.parametres_app';
  }
  if (loc.startsWith('/admin/parametres')) return 'admin_ui.shell.parametres';

  return 'admin_ui.shell.admin';
}

bool _singleSegmentAfter(String loc, String segment) {
  final uri = Uri.tryParse(loc);
  if (uri == null) return false;
  final p = uri.pathSegments;
  final i = p.indexOf(segment);
  if (i < 0 || i + 1 >= p.length) return false;
  final tail = p[i + 1];
  return tail != 'new' &&
      tail != 'categories' &&
      tail.isNotEmpty &&
      !loc.endsWith('/edit') &&
      !loc.contains('/new');
}

// ─── Desktop sidebar chrome ─────────────────────────────────────────

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.collapsed,
    required this.navItems,
  });

  final bool collapsed;
  final List<Widget> navItems;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final width = collapsed ? 72.0 : AdminUiColors.sidebarWidth;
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
            border: Border(
              right: BorderSide(color: c.sidebarBorder),
            ),
          ),
          child: ClipRect(
            child: _SidebarScaffold(
              collapsed: collapsed,
              navItems: navItems,
            ),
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
  Widget build(BuildContext context) {
    return SafeArea(
      child: _SidebarScaffold(
        collapsed: false,
        navItems: navItems,
      ),
    );
  }
}

class _SidebarScaffold extends StatelessWidget {
  const _SidebarScaffold({
    required this.collapsed,
    required this.navItems,
  });

  final bool collapsed;
  final List<Widget> navItems;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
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
            name: user?.name ?? 'admin_ui.shell.user'.tr(),
            initials: initials,
            avatarUrl: user?.avatar,
            onSettings: () => context.go('/admin/settings'),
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
    final c = AdminUiColors.of(context);
    return Container(
      height: 64,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: c.sidebarBorder),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AdminUiSpacing.md),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AdminUiRadius.md),
              child: Image.asset(
                'assets/logo/logo_pe.jpg',
                width: 32,
                height: 32,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                errorBuilder: (_, __, ___) => Container(
                  width: 32,
                  height: 32,
                  color: AdminUiColors.primaryLight,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.school_rounded,
                    size: 20,
                    color: AdminUiColors.primary,
                  ),
                ),
              ),
            ),
            if (!collapsed) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'app.name'.tr(),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFFFFFFF),
                    letterSpacing: -0.2,
                    decoration: TextDecoration.none,
                    decorationColor: Color(0x00000000),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ],
        ),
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
    final c = AdminUiColors.of(context);
    if (collapsed) {
      return SizedBox(
        height: 72,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ProfAvatar(
              imageUrl: avatarUrl,
              initials: initials,
              size: ProfAvatarSize.small,
            ),
            IconButton(
              tooltip: 'admin_ui.topbar.settings'.tr(),
              onPressed: onSettings,
              icon: Icon(Icons.settings_outlined, color: c.sidebarItemIcon),
            ),
            IconButton(
              tooltip: 'auth.logout'.tr(),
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
          border: Border(
            top: BorderSide(color: c.userCardBorder),
          ),
        ),
        child: Padding(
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: c.tableRowHover,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'admin_ui.shell.role_admin'.tr(),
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
                    tooltip: 'admin_ui.topbar.settings'.tr(),
                    onPressed: onSettings,
                    icon: Icon(
                      Icons.settings_outlined,
                      color: c.sidebarItemIcon,
                    ),
                  ),
                  IconButton(
                    tooltip: 'auth.logout'.tr(),
                    onPressed: onLogout,
                    icon: Icon(Icons.logout, color: c.sidebarItemIcon),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Nav items (shared: drawer & desktop) ──────────────────────────

List<Widget> _buildAdminSidebarNav({
  required BuildContext context,
  required String location,
  required bool narrow,
  required bool coursesExpanded,
  required bool etudiantsExpanded,
  required VoidCallback onCoursesToggle,
  required VoidCallback onEtudiantsToggle,
  VoidCallback? onNavigate,
}) {
  void go(String path) {
    context.go(path);
    onNavigate?.call();
  }

  final loc = location;

  Widget sectionLabel(String key) {
    final c = AdminUiColors.of(context);
    if (narrow) return const SizedBox(height: AdminUiSpacing.sm);
    return Padding(
      padding: const EdgeInsets.only(
          left: AdminUiSpacing.md, top: 20, bottom: AdminUiSpacing.sm),
      child: Text(
        key.tr(),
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

  return [
    sectionLabel('admin_ui.nav.section_tableau'),
    _NavTile(
      narrow: narrow,
      icon: Icons.home_outlined,
      labelKey: 'admin_ui.nav.dashboard',
      selected: loc == '/admin/dashboard',
      onTap: () => go('/admin/dashboard'),
    ),
    sectionLabel('admin_ui.nav.section_gestion_centre'),
    _NavTile(
      narrow: narrow,
      icon: Icons.person_outlined,
      labelKey: 'admin_ui.nav.teachers_subjects',
      selected: loc.startsWith('/admin/enseignants'),
      onTap: () => go('/admin/enseignants'),
    ),
    _EtudiantsExpandable(
      narrow: narrow,
      location: loc,
      expanded: etudiantsExpanded,
      onToggle: onEtudiantsToggle,
      onParentTap: () => go('/admin/etudiants'),
      onChildPresences: () => go('/admin/etudiants/presences'),
      onChildPartis: () => go('/admin/etudiants/partis'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.layers_outlined,
      labelKey: 'admin_ui.nav.school_levels',
      selected: loc.startsWith('/admin/niveaux-scolaires'),
      onTap: () => go('/admin/niveaux-scolaires'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.menu_book_outlined,
      labelKey: 'admin_ui.nav.subjects_referentiel',
      selected: loc.startsWith('/admin/matieres'),
      onTap: () => go('/admin/matieres'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.groups_outlined,
      labelKey: 'admin_ui.nav.groups',
      selected: loc.startsWith('/admin/groupes'),
      onTap: () => go('/admin/groupes'),
    ),
    sectionLabel('admin_ui.nav.section_courses'),
    _CoursesExpandable(
      narrow: narrow,
      location: loc,
      expanded: coursesExpanded,
      onToggle: onCoursesToggle,
      onCategories: () => go('/admin/formations/categories'),
      onCours: () => go('/admin/cours'),
      onFormations: () => go('/admin/formations'),
      onLiveCourses: () => go('/admin/live-courses'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.inventory_2_outlined,
      labelKey: 'admin_ui.nav.course_packs',
      selected: loc.startsWith('/admin/packs'),
      onTap: () => go('/admin/packs'),
    ),
    sectionLabel('admin_ui.nav.section_academic'),
    _NavTile(
      narrow: narrow,
      icon: Icons.calendar_month_outlined,
      labelKey: 'admin_ui.nav.timetable',
      selected: loc.startsWith('/admin/emploi-du-temps'),
      onTap: () => go('/admin/emploi-du-temps'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.bar_chart_outlined,
      labelKey: 'admin_ui.nav.reports',
      selected: loc.startsWith('/admin/rapports'),
      onTap: () => go('/admin/rapports'),
    ),
    sectionLabel('admin_ui.nav.section_finance'),
    _NavTile(
      narrow: narrow,
      icon: Icons.payments_outlined,
      labelKey: 'admin_ui.nav.monthly_payments',
      selected: loc.startsWith('/admin/paiements'),
      onTap: () => go('/admin/paiements'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.receipt_long_outlined,
      labelKey: 'admin_ui.nav.fees',
      selected: loc.startsWith('/admin/frais'),
      onTap: () => go('/admin/frais'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.receipt_long_outlined,
      labelKey: 'admin_ui.nav.expenses',
      selected: loc.startsWith('/admin/depenses'),
      onTap: () => go('/admin/depenses'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.subscriptions_outlined,
      labelKey: 'admin_ui.nav.lms_subscriptions',
      selected: loc.startsWith('/admin/abonnements'),
      onTap: () => go('/admin/abonnements'),
    ),
    sectionLabel('admin_ui.nav.section_comm'),
    _NavTile(
      narrow: narrow,
      icon: Icons.notifications_outlined,
      labelKey: 'admin_ui.nav.notifications',
      selected: loc.startsWith('/admin/notifications'),
      onTap: () => go('/admin/notifications'),
    ),
    sectionLabel('admin_ui.nav.section_admin'),
    _NavTile(
      narrow: narrow,
      icon: Icons.business_outlined,
      labelKey: 'admin_ui.nav.my_centre',
      selected: loc == '/admin/parametres',
      onTap: () => go('/admin/parametres'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.settings_outlined,
      labelKey: 'admin_ui.nav.app_settings',
      selected: loc == '/admin/parametres/app',
      onTap: () => go('/admin/parametres/app'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.language_rounded,
      labelKey: 'admin_ui.nav.languages',
      selected: loc == '/admin/parametres/langues',
      onTap: () => go('/admin/parametres/langues'),
    ),
    _NavTile(
      narrow: narrow,
      icon: Icons.support_agent_rounded,
      labelKey: 'admin_ui.nav.support',
      selected: loc.startsWith('/admin/support'),
      onTap: () => go('/admin/support'),
    ),
    const SizedBox(height: AdminUiSpacing.md),
  ];
}

class _NavTile extends StatefulWidget {
  const _NavTile({
    required this.narrow,
    required this.icon,
    required this.labelKey,
    required this.selected,
    required this.onTap,
  });

  final bool narrow;
  final IconData icon;
  final String labelKey;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_NavTile> createState() => _NavTileState();
}

class _NavTileState extends State<_NavTile> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final bg = widget.selected
        ? c.sidebarActiveBg
        : (_hover ? AdminUiColors.sidebarHoverBg : const Color(0x00000000));
    final textC = widget.selected ? c.sidebarActive : c.sidebarItemText;
    final iconC = widget.selected ? const Color(0xFF818CF8) : c.sidebarItemIcon;

    if (widget.narrow) {
      return Tooltip(
        message: widget.labelKey.tr(),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Material(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: widget.onTap,
              child: Container(
                height: AdminUiColors.sidebarItemHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: widget.selected
                      ? const Border(
                          left: BorderSide(color: Color(0xFF6366F1), width: 3),
                        )
                      : null,
                ),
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
            borderRadius: BorderRadius.circular(AdminUiRadius.md),
          ),
          child: Material(
            color: const Color(0x00000000),
            child: InkWell(
              borderRadius: BorderRadius.circular(AdminUiRadius.md),
              onTap: widget.onTap,
              hoverColor: AdminUiColors.sidebarHoverBg,
              child: SizedBox(
                height: AdminUiColors.sidebarItemHeight,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
                  child: Row(
                    children: [
                      Icon(widget.icon, size: 20, color: iconC),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.labelKey.tr(),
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

class _EtudiantsExpandable extends StatelessWidget {
  const _EtudiantsExpandable({
    required this.narrow,
    required this.location,
    required this.expanded,
    required this.onToggle,
    required this.onParentTap,
    required this.onChildPresences,
    required this.onChildPartis,
  });

  final bool narrow;
  final String location;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onParentTap;
  final VoidCallback onChildPresences;
  final VoidCallback onChildPartis;

  @override
  Widget build(BuildContext context) {
    final loc = location;
    final presencesSel = loc.startsWith('/admin/etudiants/presences');
    final partisSel = loc.startsWith('/admin/etudiants/partis');
    final tousSel =
        loc.startsWith('/admin/etudiants') && !partisSel && !presencesSel;

    if (narrow) {
      return _NavTile(
        narrow: true,
        icon: Icons.school_outlined,
        labelKey: 'admin_ui.nav.students',
        selected: loc.startsWith('/admin/etudiants'),
        onTap: onParentTap,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ExpandParentRow(
          icon: Icons.school_outlined,
          labelKey: 'admin_ui.nav.students',
          selected: tousSel || partisSel || presencesSel,
          expanded: expanded,
          onChevron: onToggle,
          onRowTap: onParentTap,
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsetsDirectional.only(start: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ChildNavTile(
                  icon: Icons.people_outline,
                  label: 'admin_ui.nav.students_all'.tr(),
                  selected: tousSel,
                  onTap: onParentTap,
                  enabled: true,
                ),
                _ChildNavTile(
                  icon: Icons.fact_check_outlined,
                  label: 'admin_ui.nav.students_presence'.tr(),
                  selected: presencesSel,
                  onTap: onChildPresences,
                  enabled: true,
                ),
                _ChildNavTile(
                  icon: Icons.exit_to_app_outlined,
                  label: 'admin_ui.nav.students_left'.tr(),
                  selected: partisSel,
                  onTap: onChildPartis,
                  enabled: true,
                ),
              ],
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

class _CoursesExpandable extends StatelessWidget {
  const _CoursesExpandable({
    required this.narrow,
    required this.location,
    required this.expanded,
    required this.onToggle,
    required this.onCategories,
    required this.onCours,
    required this.onFormations,
    required this.onLiveCourses,
  });

  final bool narrow;
  final String location;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onCategories;
  final VoidCallback onCours;
  final VoidCallback onFormations;
  final VoidCallback onLiveCourses;

  @override
  Widget build(BuildContext context) {
    final loc = location;
    final inCategories = loc.startsWith('/admin/formations/categories');
    final inCoursCentre = loc.startsWith('/admin/cours');
    final inLiveCourses = loc.startsWith('/admin/live-courses');
    final inCentreFormations = loc.startsWith('/admin/formations');
    final inFormationsOnly = inCentreFormations && !inCategories;
    final inTree = inCentreFormations || inCoursCentre || inLiveCourses;

    if (narrow) {
      return _NavTile(
        narrow: true,
        icon: Icons.menu_book_outlined,
        labelKey: 'admin_ui.nav.course_mgmt',
        selected: inTree,
        onTap: onCours,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ExpandParentRow(
          icon: Icons.menu_book_outlined,
          labelKey: 'admin_ui.nav.course_mgmt',
          selected: inTree,
          expanded: expanded,
          onChevron: onToggle,
          onRowTap: onToggle,
        ),
        AnimatedCrossFade(
          firstChild: const SizedBox.shrink(),
          secondChild: Padding(
            padding: const EdgeInsetsDirectional.only(start: 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ChildNavTile(
                  icon: Icons.category_outlined,
                  label: 'admin_ui.nav.categories'.tr(),
                  selected: inCategories,
                  onTap: onCategories,
                  enabled: true,
                ),
                _ChildNavTile(
                  icon: Icons.school_outlined,
                  label: 'admin_ui.nav.cours_centre'.tr(),
                  selected: inCoursCentre,
                  onTap: onCours,
                  enabled: true,
                ),
                _ChildNavTile(
                  icon: Icons.play_circle_outlined,
                  label: 'admin_ui.nav.formations'.tr(),
                  selected: inFormationsOnly,
                  onTap: onFormations,
                  enabled: true,
                ),
                _ChildNavTile(
                  icon: Icons.podcasts_outlined,
                  label: 'admin_ui.nav.live_courses'.tr(),
                  selected: inLiveCourses,
                  onTap: onLiveCourses,
                  enabled: true,
                ),
              ],
            ),
          ),
          crossFadeState:
              expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
          duration: const Duration(milliseconds: 220),
        ),
      ],
    );
  }
}

class _ExpandParentRow extends StatefulWidget {
  const _ExpandParentRow({
    required this.icon,
    required this.labelKey,
    required this.selected,
    required this.expanded,
    required this.onChevron,
    required this.onRowTap,
  });

  final IconData icon;
  final String labelKey;
  final bool selected;
  final bool expanded;
  final VoidCallback onChevron;
  final VoidCallback onRowTap;

  @override
  State<_ExpandParentRow> createState() => _ExpandParentRowState();
}

class _ExpandParentRowState extends State<_ExpandParentRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final bg = widget.selected
        ? c.sidebarActiveBg
        : (_hover ? AdminUiColors.sidebarHoverBg : const Color(0x00000000));
    final textC = widget.selected ? c.sidebarActive : c.sidebarItemText;
    final iconC = widget.selected ? const Color(0xFF818CF8) : c.sidebarItemIcon;

    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: AdminUiColors.sidebarItemHeight,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: widget.onRowTap,
                    hoverColor: AdminUiColors.sidebarHoverBg,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(widget.icon, size: 20, color: iconC),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              widget.labelKey.tr(),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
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
                IconButton(
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 36, minHeight: 36),
                  onPressed: widget.onChevron,
                  icon: AnimatedRotation(
                    turns: widget.expanded ? 0.25 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.chevron_right,
                      color: iconC,
                      size: 22,
                    ),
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

class _ChildNavTile extends StatelessWidget {
  const _ChildNavTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.enabled,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final textC = enabled
        ? (selected ? c.sidebarActive : c.sidebarItemText)
        : c.sidebarItemIcon.withValues(alpha: 0.45);
    final iconC = textC;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected ? c.sidebarActiveBg : const Color(0x00000000),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: enabled ? onTap : null,
          hoverColor:
              enabled ? AdminUiColors.sidebarHoverBg : const Color(0x00000000),
          child: Container(
            height: 40,
            padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: iconC),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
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

// ─── Top bar ───────────────────────────────────────────────────────

class _AnimatedHeaderNavButton extends StatefulWidget {
  const _AnimatedHeaderNavButton({
    required this.onPressed,
    required this.icon,
    required this.tooltip,
  });

  final VoidCallback onPressed;
  final IconData icon;
  final String tooltip;

  @override
  State<_AnimatedHeaderNavButton> createState() =>
      _AnimatedHeaderNavButtonState();
}

class _AnimatedHeaderNavButtonState extends State<_AnimatedHeaderNavButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final borderBase = c.borderColor.withValues(alpha: 0.7);
    final borderHover = AdminUiColors.primary.withValues(alpha: 0.35);

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedScale(
          scale: _hover ? 1.05 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: _hover ? c.tableRowHover : c.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _hover ? borderHover : borderBase,
                width: 1,
              ),
              boxShadow: _hover
                  ? [
                      BoxShadow(
                        color: AdminUiColors.primary.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: const Color(0xFF000000).withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
            ),
            child: Material(
              color: const Color(0x00000000),
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onPressed,
                hoverColor: AdminUiColors.primary.withValues(alpha: 0.06),
                splashColor: AdminUiColors.primary.withValues(alpha: 0.12),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Icon(
                    widget.icon,
                    size: 22,
                    color: c.textSecondary,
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

class _AdminTopBar extends StatelessWidget {
  const _AdminTopBar({
    required this.location,
    required this.pageTitle,
    required this.onLeadingNavToggle,
    required this.leadingNavIcon,
    required this.useDrawerNav,
    required this.unreadChat,
    required this.unreadNotif,
    required this.onRefreshPage,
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
  final int unreadChat;
  final int unreadNotif;
  final VoidCallback onRefreshPage;
  final String userName;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final welcome = location == '/admin/dashboard';
    final navTooltip = useDrawerNav
        ? MaterialLocalizations.of(context).openAppDrawerTooltip
        : (leadingNavIcon == Icons.menu_open_rounded
            ? 'admin_ui.shell.expand_sidebar'.tr()
            : 'admin_ui.shell.collapse_sidebar'.tr());

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      height: AdminUiColors.topBarHeight,
      decoration: BoxDecoration(
        color: c.topBarBg,
        border: Border(
          bottom: BorderSide(color: c.sidebarBorder),
        ),
        boxShadow: Theme.of(context).brightness == Brightness.dark
            ? [
                BoxShadow(
                  color: const Color(0xFF000000).withValues(alpha: 0.3),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                )
              ]
            : AdminUiShadows.topBar,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AdminUiLayout.pageGutter),
      child: Material(
        type: MaterialType.transparency,
        child: Row(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  _AnimatedHeaderNavButton(
                    onPressed: onLeadingNavToggle,
                    icon: leadingNavIcon,
                    tooltip: navTooltip,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: welcome
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'admin_ui.shell.welcome_hi'.tr(),
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                  color: c.textPrimary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'admin_ui.shell.welcome_center_tagline'.tr(),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: c.textSecondary,
                                  height: 1.25,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          )
                        : Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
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
                  ),
                ],
              ),
            ),
            _TopIconBadge(
              icon: Icons.chat_bubble_outline,
              count: unreadChat,
              onTap: () => context.push('/chat'),
            ),
            const SizedBox(width: AdminUiSpacing.xs),
            _TopIconBadge(
              icon: Icons.notifications_outlined,
              count: unreadNotif,
              onTap: () => context.push('/notifications'),
            ),
            const SizedBox(width: AdminUiSpacing.sm),
            Tooltip(
              message: 'admin_ui.refresh'.tr(),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: c.textPrimary,
                  side: BorderSide(color: c.borderColor),
                  padding: const EdgeInsets.all(9),
                  minimumSize: const Size(40, 40),
                ),
                onPressed: onRefreshPage,
                child: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ),
            const SizedBox(width: AdminUiSpacing.sm),
            _LocaleDropdown(),
            const SizedBox(width: AdminUiSpacing.sm),
            const _ThemeToggleButton(),
            const SizedBox(width: AdminUiSpacing.sm),
            _UserMenuButton(
              userName: userName,
              initials: initials,
              avatarUrl: avatarUrl,
              onProfile: () => context.go('/admin/parametres'),
              onSettings: () => context.go('/admin/settings'),
              onLogout: onLogout,
            ),
            const SizedBox(width: AdminUiSpacing.xs),
          ],
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton();

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    return Consumer<AdminThemeProvider>(
      builder: (context, provider, _) {
        final isDark = provider.mode == ThemeMode.dark;
        final isSystem = provider.mode == ThemeMode.system;
        return Material(
          color: const Color(0x00000000),
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            hoverColor:
                isDark ? const Color(0xFF243044) : const Color(0xFFF3F4F6),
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
                transitionBuilder: (child, animation) {
                  return FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.9, end: 1.0)
                          .animate(animation),
                      child: child,
                    ),
                  );
                },
                child: isSystem
                    ? const Icon(
                        Icons.brightness_auto_rounded,
                        key: ValueKey('system'),
                        color: Color(0xFF6B7280),
                        size: 22,
                      )
                    : isDark
                        ? const Icon(
                            Icons.light_mode_rounded,
                            key: ValueKey('light'),
                            color: Color(0xFFF59E0B),
                            size: 22,
                          )
                        : const Icon(
                            Icons.dark_mode_rounded,
                            key: ValueKey('dark'),
                            color: Color(0xFF6B7280),
                            size: 22,
                          ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LocaleDropdown extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    final locale = context.locale;
    final items = [
      _LocaleItem(const Locale('fr'), 'Fr'),
      _LocaleItem(const Locale('en'), 'En'),
      _LocaleItem(const Locale('ar'), 'Ar'),
    ];
    final current = items.firstWhere(
      (e) => e.locale.languageCode == locale.languageCode,
      orElse: () => items.first,
    );

    return PopupMenuButton<Locale>(
      tooltip: 'admin_ui.shell.language'.tr(),
      child: Material(
        color: c.inputBg,
        borderRadius: BorderRadius.circular(AdminUiRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
          hoverColor: c.tableRowHover,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              border: Border.all(color: c.inputBorder),
              borderRadius: BorderRadius.circular(AdminUiRadius.md),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.translate_rounded,
                  size: 20,
                  color: c.textPrimary,
                ),
                const SizedBox(width: 6),
                Text(
                  current.code,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  size: 20,
                  color: c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
      itemBuilder: (ctx) => [
        for (final e in items)
          PopupMenuItem<Locale>(
            value: e.locale,
            child: Row(
              children: [
                Icon(
                  Icons.translate_rounded,
                  size: 18,
                  color: c.textPrimary,
                ),
                const SizedBox(width: 8),
                Text(
                  e.code,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
      ],
      onSelected: (loc) => context.setLocale(loc),
    );
  }
}

class _LocaleItem {
  const _LocaleItem(this.locale, this.code);
  final Locale locale;
  final String code;
}

class _UserMenuButton extends StatelessWidget {
  const _UserMenuButton({
    required this.userName,
    required this.initials,
    this.avatarUrl,
    required this.onProfile,
    required this.onSettings,
    required this.onLogout,
  });

  final String userName;
  final String initials;
  final String? avatarUrl;
  final VoidCallback onProfile;
  final VoidCallback onSettings;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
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
                  'admin_ui.shell.role_admin'.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
            Icon(Icons.arrow_drop_down, color: c.sidebarItemIcon, size: 22),
          ],
        ),
      ),
      itemBuilder: (ctx) => [
        PopupMenuItem(
          value: 'profile',
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.person_outline, size: 20),
            title: Text('admin_ui.topbar.my_profile'.tr()),
          ),
        ),
        PopupMenuItem(
          value: 'settings',
          child: ListTile(
            dense: true,
            leading: const Icon(Icons.settings_outlined, size: 20),
            title: Text('admin_ui.topbar.settings'.tr()),
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(
            dense: true,
            leading:
                const Icon(Icons.logout, size: 20, color: Color(0xFFB91C1C)),
            title: Text('auth.logout'.tr()),
          ),
        ),
      ],
      onSelected: (v) {
        switch (v) {
          case 'profile':
            onProfile();
            break;
          case 'settings':
            onSettings();
            break;
          case 'logout':
            onLogout();
            break;
        }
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
          placeholder: (_, __) => _initialsBox(size),
          errorWidget: (_, __, ___) => _initialsBox(size),
        ),
      );
    }
    return _initialsBox(size);
  }

  Widget _initialsBox(double size) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AdminUiColors.primary,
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
}

class _TopIconBadge extends StatelessWidget {
  const _TopIconBadge({
    required this.icon,
    required this.count,
    required this.onTap,
  });

  final IconData icon;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    return Material(
      color: const Color(0x00000000),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        hoverColor: c.tableRowHover,
        splashColor: AdminUiColors.primary.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(icon, size: 22, color: c.sidebarItemIcon),
              if (count > 0)
                Positioned(
                  right: -4,
                  top: -2,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.circle,
                    ),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      count > 9 ? '9+' : '$count',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFFFFFF),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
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

// ─── Content chrome ────────────────────────────────────────────────

class _AdminContentChrome extends StatelessWidget {
  const _AdminContentChrome({
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = AdminUiColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          color: c.contentBg,
          child: Material(
            type: MaterialType.transparency,
            child: adminUiContentBackground(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minWidth: constraints.maxWidth,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: AdminUiLayout.pagePadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: child),
                      ],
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
