import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';

class TeacherHomePage extends StatefulWidget {
  const TeacherHomePage({super.key});

  @override
  State<TeacherHomePage> createState() => _TeacherHomePageState();
}

class _TeacherHomePageState extends State<TeacherHomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final auth = context.read<AuthProvider>().user;
      final ep = context.read<ExamProvider>();
      final sp = context.read<StudentProvider>();
      final cp = context.read<ClassroomProvider>();
      await Future.wait([
        sp.loadClasses(),
        sp.loadStudents(),
        cp.loadLessons(),
        if (auth?.schoolId != null)
          ep.loadUpcomingExams(auth!.schoolId!),
      ]);
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>().user;
    final ep = context.watch<ExamProvider>();
    final sp = context.watch<StudentProvider>();
    final cp = context.watch<ClassroomProvider>();

    final pendingMarks = ep.exams.where((e) => e.needsGrades).length;
    final firstClassId =
        sp.classes.isNotEmpty ? sp.classes.first.id : null;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Gradient header ──────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, Color(0xFF7C3AED)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(28)),
              ),
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + AppSpacing.md,
                left: AppSpacing.md,
                right: AppSpacing.md,
                bottom: AppSpacing.xl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bonjour, ${auth?.name.split(' ').first ?? 'Professeur'} 👋',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Gérez votre classe et vos leçons',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor:
                            Colors.white.withValues(alpha: 0.2),
                        child: Text(
                          auth?.name.isNotEmpty == true
                              ? auth!.name[0].toUpperCase()
                              : 'P',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Quick stats row
                  Row(
                    children: [
                      _HeaderStat(
                          value: '${sp.classes.length}',
                          label: 'Classes'),
                      _HeaderStat(
                          value: '${sp.students.length}',
                          label: 'Élèves'),
                      _HeaderStat(
                          value: '${cp.lessons.length}',
                          label: 'Leçons'),
                      _HeaderStat(
                          value: '${ep.upcoming.length}',
                          label: 'Examens'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.all(AppSpacing.md),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // ── Pending marks alert ──────────────────────────────────────
                if (pendingMarks > 0) ...[
                  _AlertBanner(
                    icon: Icons.edit_note,
                    color: AppColors.warning,
                    message:
                        '$pendingMarks examen(s) en attente de notation',
                    onTap: () => context.go('/teacher/exams'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // ── Quick actions ────────────────────────────────────────────
                _SectionLabel('Actions rapides'),
                const SizedBox(height: AppSpacing.sm),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  children: [
                    _QuickAction(
                      icon: Icons.how_to_reg_outlined,
                      label: 'Appel',
                      color: AppColors.success,
                      onTap: () =>
                          context.push('/teacher/attendance'),
                    ),
                    _QuickAction(
                      icon: Icons.people_outline,
                      label: 'Élèves',
                      color: AppColors.secondary,
                      onTap: () =>
                          context.go('/teacher/students'),
                    ),
                    _QuickAction(
                      icon: Icons.quiz_outlined,
                      label: 'Examens',
                      color: AppColors.warning,
                      onTap: () => context.go('/teacher/exams'),
                    ),
                    _QuickAction(
                      icon: Icons.videocam_outlined,
                      label: 'Live',
                      color: AppColors.error,
                      onTap: () =>
                          context.push('/teacher/live'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── SmartClass section ───────────────────────────────────────
                _SectionHeader(
                  icon: Icons.cast_for_education_outlined,
                  title: 'SmartClass',
                  subtitle: 'Outils de classe intelligents',
                  color: AppColors.primary,
                ),
                const SizedBox(height: AppSpacing.sm),
                _FeatureGrid(
                  items: [
                    _FeatureItem(
                      icon: Icons.picture_as_pdf_outlined,
                      title: 'Mes Leçons',
                      subtitle: 'PDF + annotations',
                      color: AppColors.primary,
                      onTap: () =>
                          context.push('/teacher/classroom'),
                    ),
                    _FeatureItem(
                      icon: Icons.draw_outlined,
                      title: 'Tableau numérique',
                      subtitle: 'Dessin + zoom',
                      color: const Color(0xFF7C3AED),
                      onTap: () =>
                          context.push('/teacher/classroom'),
                    ),
                    _FeatureItem(
                      icon: Icons.casino_outlined,
                      title: 'Gamification',
                      subtitle: 'Tirage + timer',
                      color: AppColors.warning,
                      onTap: () => cp.lessons.isNotEmpty
                          ? context.push(
                              '/teacher/classroom-viewer/${cp.lessons.first.id}')
                          : context.push('/teacher/classroom'),
                    ),
                    _FeatureItem(
                      icon: Icons.play_circle_outline,
                      title: 'Médias',
                      subtitle: 'Vidéos + fichiers',
                      color: AppColors.success,
                      onTap: () =>
                          context.push('/teacher/classroom'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // ── Analytics section ────────────────────────────────────────
                _SectionHeader(
                  icon: Icons.bar_chart_outlined,
                  title: 'Analytics',
                  subtitle: 'Performance et statistiques',
                  color: AppColors.secondary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _NavCard(
                        icon: Icons.insights_outlined,
                        title: 'Tableau analytique',
                        subtitle:
                            'Moyennes, distribution, tendances',
                        color: AppColors.secondary,
                        onTap: () =>
                            context.push('/teacher/analytics'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _NavCard(
                        icon: Icons.picture_as_pdf_outlined,
                        title: 'Exporter PDF',
                        subtitle: 'Bulletins et rapports',
                        color: AppColors.error,
                        onTap: () =>
                            context.push('/teacher/reports-export'),
                      ),
                    ),
                  ],
                ),
                if (firstClassId != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _NavCard(
                    icon: Icons.grade_outlined,
                    title: 'Carnet de notes',
                    subtitle: 'Notes par classe et matière',
                    color: AppColors.primary,
                    onTap: () => context
                        .push('/teacher/gradebook/$firstClassId'),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                // ── Management section ────────────────────────────────────────
                _SectionHeader(
                  icon: Icons.manage_accounts_outlined,
                  title: 'Gestion',
                  subtitle: 'Élèves, matières et emploi du temps',
                  color: AppColors.success,
                ),
                const SizedBox(height: AppSpacing.sm),
                _FeatureGrid(
                  items: [
                    _FeatureItem(
                      icon: Icons.person_add_outlined,
                      title: 'Mes élèves',
                      subtitle: '${sp.students.length} inscrits',
                      color: AppColors.success,
                      onTap: () =>
                          context.go('/teacher/students'),
                    ),
                    _FeatureItem(
                      icon: Icons.book_outlined,
                      title: 'Matières',
                      subtitle: 'Gérer les matières',
                      color: const Color(0xFF8B5CF6),
                      onTap: () =>
                          context.push('/teacher/subjects'),
                    ),
                    _FeatureItem(
                      icon: Icons.calendar_today_outlined,
                      title: 'Emploi du temps',
                      subtitle: 'Planifier les cours',
                      color: AppColors.secondary,
                      onTap: () =>
                          context.go('/teacher/timetable'),
                    ),
                    _FeatureItem(
                      icon: Icons.assignment_outlined,
                      title: 'Mon profil',
                      subtitle: 'Infos et paramètres',
                      color: AppColors.warning,
                      onTap: () =>
                          context.push('/teacher/portal'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
              ]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/attendance'),
        icon: const Icon(Icons.how_to_reg_outlined),
        label: Text('attendance.mark'.tr()),
      ),
    );
  }
}

// ── Sub-widgets ──────────────────────────────────────────────────────────────

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.value, required this.label});
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 10)),
        ],
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  const _AlertBanner({
    required this.icon,
    required this.color,
    required this.message,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String message;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: Text(message,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w600))),
            Icon(Icons.chevron_right, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: AppTextStyles.forLocale(
          context,
          color: Theme.of(context).colorScheme.onSurface,
          size: 15,
          weight: FontWeight.w700,
        ));
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 15,
                    weight: FontWeight.w700,
                  )),
              Text(subtitle,
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55))),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      child: Container(
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border:
              Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _FeatureItem {
  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
}

class _FeatureGrid extends StatelessWidget {
  const _FeatureGrid({required this.items});
  final List<_FeatureItem> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.7,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return InkWell(
          onTap: item.onTap,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(AppRadius.medium),
              border: Border.all(
                  color: item.color.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: item.color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child:
                      Icon(item.icon, color: item.color, size: 20),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12)),
                      Text(item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 10,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.55))),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.elevated,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55))),
              ],
            ),
          ),
          Icon(Icons.chevron_right,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
              size: 18),
        ],
      ),
    );
  }
}
