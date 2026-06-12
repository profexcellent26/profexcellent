import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/shared/school_admin/teacher/presentation/layouts/teacher_web_layout.dart';

/// Official **Teacher Web** dashboard (`/prof/web`).
///
/// Uses [TeacherWebLayout] only (no nested [ProfTeacherShellScreen]). Registered in
/// [GoRouter] alongside other `/prof/*` routes; shares [ProfV2Provider] from
/// [ProfExcellentEntry].
class TeacherWebDashboardScreen extends StatefulWidget {
  const TeacherWebDashboardScreen({super.key});

  @override
  State<TeacherWebDashboardScreen> createState() =>
      _TeacherWebDashboardScreenState();
}

class _TeacherWebDashboardScreenState extends State<TeacherWebDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadDashboard();
      p.loadEtudiants();
      p.loadSeances();
      p.loadGroupes();
    });
  }

  int _railIndexForPath(String path) {
    if (path.startsWith('/prof/web')) return 0;
    if (path.startsWith('/prof/seances')) return 1;
    if (path.startsWith('/prof/etudiants')) return 2;
    return 0;
  }

  void _onRailSelected(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/prof/web');
        break;
      case 1:
        context.go('/prof/seances');
        break;
      case 2:
        context.go('/prof/etudiants');
        break;
      default:
        context.go('/prof/web');
    }
  }

  NavigationRail _buildRail(BuildContext context, String location) {
    final idx = _railIndexForPath(location);
    return NavigationRail(
      selectedIndex: idx.clamp(0, 2),
      onDestinationSelected: (i) => _onRailSelected(context, i),
      labelType: NavigationRailLabelType.all,
      leading: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: FloatingActionButton.small(
          elevation: 0,
          heroTag: 'teacher_web_classic',
          onPressed: () => context.go('/prof/dashboard'),
          tooltip: 'Vue classique (menu latéral)',
          child: const Icon(Icons.view_sidebar_outlined),
        ),
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard_rounded),
          label: Text('Web'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.calendar_month_outlined),
          label: Text('Séances'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.people_outline),
          label: Text('Élèves'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    final p = context.watch<ProfV2Provider>();
    final theme = Theme.of(context);
    final data = p.dashboard ?? {};
    final locale = Localizations.localeOf(context).toString();
    final fmt = NumberFormat.decimalPattern(locale);

    final students = _toInt(data['mes_etudiants_count'] ?? p.etudiants.length);
    final groups = _toInt(data['groupes_count'] ?? p.groupes.length);
    final revMensuel =
        _toDouble(data['revenu_mensuel'] ?? data['revenu_ce_mois'] ?? 0);

    return Theme(
      data: profUiThemeOverlay(context),
      child: TeacherWebLayout(
        title: 'Tableau de bord Web',
        navigationRail: _buildRail(context, loc),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              p.loadDashboard();
              p.loadEtudiants();
              p.loadSeances();
              p.loadGroupes();
            },
          ),
          IconButton(
            tooltip: 'Vue classique',
            icon: const Icon(Icons.view_sidebar_outlined),
            onPressed: () => context.go('/prof/dashboard'),
          ),
          const SizedBox(width: 8),
        ],
        child: ColoredBox(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          child: Align(
            alignment: Alignment.topCenter,
            child: p.loading && p.dashboard == null
                ? const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: ProfSkeletonLoader(variant: ProfSkeletonVariant.card),
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 28,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Teacher Dashboard (Web)',
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: ProfUiColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Vue d’ensemble — données synchronisées avec votre espace enseignant',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: ProfUiColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 28),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _WebMetricCard(
                                  icon: Icons.groups_outlined,
                                  label: 'Students',
                                  value: fmt.format(students),
                                  tint: const Color(0xFF4F46E5),
                                  onTap: () =>
                                      context.go('/prof/etudiants'),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: _WebMetricCard(
                                  icon: Icons.layers_outlined,
                                  label: 'Groups',
                                  value: fmt.format(groups),
                                  tint: const Color(0xFF0F766E),
                                  onTap: () =>
                                      context.go('/prof/groupes'),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: _WebMetricCard(
                                  icon: Icons.payments_outlined,
                                  label: 'Revenue (mois)',
                                  value:
                                      '${fmt.format(revMensuel.round())} DA',
                                  tint: const Color(0xFF059669),
                                  onTap: () =>
                                      context.go('/prof/finance'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  static int _toInt(dynamic v) => int.tryParse('$v') ?? 0;
  static double _toDouble(dynamic v) => double.tryParse('$v') ?? 0.0;
}

class _WebMetricCard extends StatelessWidget {
  const _WebMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.tint,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Material(
      elevation: 0,
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: tint, size: 22),
              ),
              const SizedBox(height: 16),
              Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ProfUiColors.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: ProfUiColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
