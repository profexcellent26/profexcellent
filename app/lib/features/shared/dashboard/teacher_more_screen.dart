import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/providers/theme_provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/notifications/screens/notification_preferences_screen.dart';

/// Teacher "Plus" tab — organized into sections matching admin panel.
class TeacherMoreScreen extends StatelessWidget {
  const TeacherMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = context.watch<ThemeProvider>();
    final user = auth.user;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('nav.more'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // ── Profile card ─────────────────────────────────────────────────
          Card(
            elevation: 0,
            color: scheme.surfaceContainerHighest,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.15),
                    child: Text(
                      user?.name.isNotEmpty == true
                          ? user!.name[0].toUpperCase()
                          : 'P',
                      style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?.name ?? '—',
                          style: AppTextStyles.forLocale(
                            context,
                            color: scheme.onSurface,
                            size: 17,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          user?.email ?? '',
                          style: AppTextStyles.forLocale(
                            context,
                            color: scheme.onSurface.withValues(alpha: 0.6),
                            size: 12,
                            weight: FontWeight.w400,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary
                                .withValues(alpha: 0.12),
                            borderRadius:
                                BorderRadius.circular(AppRadius.small),
                          ),
                          child: const Text('Enseignant',
                              style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => context.push('/teacher/portal'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // ── SmartClass ───────────────────────────────────────────────────
          _Section(
            icon: Icons.cast_for_education_outlined,
            title: 'SmartClass',
            color: AppColors.primary,
          ),
          _Tile(
            icon: Icons.picture_as_pdf_outlined,
            color: AppColors.primary,
            title: 'Mes leçons',
            subtitle: 'PDF, annotations et gamification',
            onTap: () => context.push('/teacher/classroom'),
          ),
          _Tile(
            icon: Icons.videocam_outlined,
            color: AppColors.error,
            title: 'Cours en direct',
            subtitle: 'Gérer une session live',
            onTap: () => context.push('/teacher/live'),
          ),
          _Tile(
            icon: Icons.casino_outlined,
            color: AppColors.warning,
            title: 'Gamification',
            subtitle: 'Tirage aléatoire, timer, animations',
            onTap: () => context.push('/teacher/classroom'),
          ),
          _Tile(
            icon: Icons.play_circle_outline,
            color: AppColors.success,
            title: 'Médias éducatifs',
            subtitle: 'Vidéos et ressources attachées',
            onTap: () => context.push('/teacher/classroom'),
          ),
          const Divider(height: AppSpacing.lg),

          // ── Analytics & Reports ──────────────────────────────────────────
          _Section(
            icon: Icons.bar_chart_outlined,
            title: 'Analytics & Rapports',
            color: AppColors.secondary,
          ),
          _Tile(
            icon: Icons.insights_outlined,
            color: AppColors.secondary,
            title: 'Tableau de bord analytique',
            subtitle: 'Moyennes, distribution, tendances',
            onTap: () => context.push('/teacher/analytics'),
          ),
          _Tile(
            icon: Icons.picture_as_pdf_outlined,
            color: AppColors.error,
            title: 'Exporter des rapports PDF',
            subtitle: 'Bulletins élèves et rapports de classe',
            onTap: () => context.push('/teacher/reports-export'),
          ),
          _Tile(
            icon: Icons.grade_outlined,
            color: AppColors.primary,
            title: 'Carnet de notes',
            subtitle: 'Notes par classe et par matière',
            onTap: () => context.push('/teacher/exams'),
          ),
          const Divider(height: AppSpacing.lg),

          // ── Gestion ──────────────────────────────────────────────────────
          _Section(
            icon: Icons.manage_accounts_outlined,
            title: 'Gestion',
            color: AppColors.success,
          ),
          _Tile(
            icon: Icons.people_outline,
            color: AppColors.success,
            title: 'Mes élèves',
            subtitle: 'Liste, ajout et profils',
            onTap: () => context.go('/teacher/students'),
          ),
          _Tile(
            icon: Icons.book_outlined,
            color: const Color(0xFF8B5CF6),
            title: 'Matières',
            subtitle: 'Gérer les matières enseignées',
            onTap: () => context.push('/teacher/subjects'),
          ),
          _Tile(
            icon: Icons.calendar_today_outlined,
            color: AppColors.secondary,
            title: 'Emploi du temps',
            subtitle: 'Planning hebdomadaire',
            onTap: () => context.go('/teacher/timetable'),
          ),
          _Tile(
            icon: Icons.event_busy_outlined,
            color: AppColors.warning,
            title: 'Demander un congé',
            subtitle: 'Absences et congés',
            onTap: () => context.push('/teacher/leave'),
          ),
          _Tile(
            icon: Icons.receipt_long_outlined,
            color: AppColors.primary,
            title: 'Fiches de paie',
            subtitle: 'Historique des salaires',
            onTap: () => context.push('/teacher/payslips'),
          ),
          const Divider(height: AppSpacing.lg),

          // ── Paramètres ───────────────────────────────────────────────────
          _Section(
            icon: Icons.settings_outlined,
            title: 'Paramètres',
            color: AppColors.warning,
          ),
          _Tile(
            icon: Icons.notifications_outlined,
            color: AppColors.warning,
            title: 'Notifications',
            subtitle: 'Préférences de notifications',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const NotificationPreferencesScreen(),
              ),
            ),
          ),
          SwitchListTile(
            secondary: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.12),
                borderRadius:
                    BorderRadius.circular(AppRadius.small),
              ),
              child: const Icon(Icons.dark_mode_outlined,
                  color: AppColors.secondary, size: 20),
            ),
            title: Text('school_admin_more.theme'.tr()),
            subtitle: Text(theme.isLightMode ? 'Mode clair' : 'Mode sombre'),
            value: theme.isLightMode,
            onChanged: (v) => theme.setTheme(!v),
          ),
          _Tile(
            icon: Icons.language_outlined,
            color: AppColors.primary,
            title: 'school_admin_more.language'.tr(),
            subtitle: context.locale.languageCode.toUpperCase(),
            onTap: () {
              final next = context.supportedLocales.firstWhere(
                (l) => l.languageCode != context.locale.languageCode,
                orElse: () => const Locale('fr'),
              );
              context.setLocale(next);
            },
          ),
          const Divider(height: AppSpacing.lg),
          _Tile(
            icon: Icons.logout,
            color: AppColors.error,
            title: 'auth.logout'.tr(),
            subtitle: '',
            onTap: () async {
              await auth.logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.color,
  });
  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            title,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.small),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title,
          style: const TextStyle(
              fontWeight: FontWeight.w600, fontSize: 14)),
      subtitle: subtitle.isNotEmpty
          ? Text(subtitle,
              style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55)))
          : null,
      trailing: Icon(Icons.chevron_right,
          color: Theme.of(context)
              .colorScheme
              .onSurface
              .withValues(alpha: 0.3),
          size: 18),
      onTap: onTap,
    );
  }
}
