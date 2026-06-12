import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/admissions/data/models/academic_year_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_decision_model.dart';
import 'package:profexcellent/features/shared/admissions/providers/admissions_provider.dart';

class AdmissionsDashboardScreen extends StatefulWidget {
  const AdmissionsDashboardScreen({super.key});

  @override
  State<AdmissionsDashboardScreen> createState() =>
      _AdmissionsDashboardScreenState();
}

class _AdmissionsDashboardScreenState
    extends State<AdmissionsDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prov = context.read<AdmissionsProvider>();
      await prov.loadAcademicYears();
      if (!mounted) return;
      prov.loadStatistics(
          academicYearId: prov.currentYear?.id);
      prov.loadApplications(
          academicYearId: prov.currentYear?.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AdmissionsProvider>();
    final loading = prov.state == AdmissionsUiState.loading &&
        prov.applications.isEmpty;

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await prov.loadAcademicYears();
          prov.loadStatistics(academicYearId: prov.currentYear?.id);
          prov.loadApplications(academicYearId: prov.currentYear?.id);
        },
        child: loading
            ? const ProfSkeletonLoader(
                variant: ProfSkeletonVariant.listItem)
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _YearSelector(
                    years: prov.academicYears,
                    current: prov.currentYear,
                    onChanged: (y) {
                      prov.loadStatistics(academicYearId: y.id);
                      prov.loadApplications(academicYearId: y.id);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _StatsGrid(stats: prov.stats),
                  const SizedBox(height: AppSpacing.md),
                  _FunnelChart(stats: prov.stats),
                  const SizedBox(height: AppSpacing.md),
                  _QuickActions(),
                  const SizedBox(height: AppSpacing.md),
                  _RecentApplications(
                    applications: prov.applications.take(5).toList(),
                  ),
                ],
              ),
      ),
    );
  }
}

// ── Year selector ─────────────────────────────────────────────────────────────

class _YearSelector extends StatelessWidget {
  const _YearSelector({
    required this.years,
    required this.current,
    required this.onChanged,
  });
  final List<AcademicYearModel> years;
  final AcademicYearModel? current;
  final void Function(AcademicYearModel) onChanged;

  @override
  Widget build(BuildContext context) {
    if (years.isEmpty) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: years.map((y) {
          final selected = y.id == (current?.id ?? '');
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: ProfChip(
              label: '${y.name}${y.isCurrent ? ' ★' : ''}',
              variant: ProfChipVariant.filter,
              selected: selected,
              onSelected: (_) => onChanged(y),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Stats grid ────────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});
  final AdmissionStats stats;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        'admissions.stats.total'.tr(),
        stats.totalApplications,
        AppColors.primary,
        Icons.description_outlined
      ),
      (
        'admissions.stats.under_review'.tr(),
        stats.underReview,
        Colors.orange,
        Icons.visibility_outlined
      ),
      (
        'admissions.stats.interviews'.tr(),
        stats.interviewsScheduled,
        Colors.blue,
        Icons.event_outlined
      ),
      (
        'admissions.stats.accepted'.tr(),
        stats.accepted,
        AppColors.success,
        Icons.check_circle_outline
      ),
      (
        'admissions.stats.rejected'.tr(),
        stats.rejected,
        AppColors.error,
        Icons.cancel_outlined
      ),
      (
        'admissions.stats.enrolled'.tr(),
        stats.enrolled,
        AppColors.secondary,
        Icons.school_outlined
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: AppSpacing.sm,
        crossAxisSpacing: AppSpacing.sm,
        childAspectRatio: 1.0,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final (label, value, color, icon) = items[i];
        return _StatCard(
            label: label, value: value, color: color, icon: icon);
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 4),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 9, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── Funnel chart ──────────────────────────────────────────────────────────────

class _FunnelChart extends StatelessWidget {
  const _FunnelChart({required this.stats});
  final AdmissionStats stats;

  @override
  Widget build(BuildContext context) {
    final total = stats.totalApplications;
    if (total == 0) return const SizedBox.shrink();

    final steps = [
      ('Soumis', total, AppColors.primary),
      ('En révision', stats.underReview, Colors.orange),
      ('Entretien', stats.interviewsScheduled, Colors.blue),
      ('Acceptés', stats.accepted, AppColors.success),
      ('Inscrits', stats.enrolled, AppColors.secondary),
    ];

    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'admissions.dashboard'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...steps.map((s) {
            final (label, value, color) = s;
            final ratio =
                total > 0 ? (value / total).clamp(0.0, 1.0) : 0.0;
            return Padding(
              padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.xs / 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 70,
                    child: Text(
                      label,
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        backgroundColor:
                            color.withValues(alpha: 0.1),
                        valueColor:
                            AlwaysStoppedAnimation(color),
                        minHeight: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '$value',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: color),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ── Quick actions ─────────────────────────────────────────────────────────────

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            icon: const Icon(Icons.list_alt_outlined),
            label: Text('admissions.status.under_review'.tr()),
            onPressed: () => context.push(
              '/school-admin/admissions/list',
              extra: 'under_review',
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            icon: const Icon(Icons.event_outlined),
            label: Text('admissions.stats.interviews'.tr()),
            onPressed: () => context.push(
              '/school-admin/admissions/list',
              extra: 'interview_scheduled',
            ),
          ),
        ),
      ],
    );
  }
}

// ── Recent applications ───────────────────────────────────────────────────────

class _RecentApplications extends StatelessWidget {
  const _RecentApplications({required this.applications});
  final List<dynamic> applications;

  @override
  Widget build(BuildContext context) {
    if (applications.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'admissions.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 14,
                weight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.push('/school-admin/admissions/list'),
              child: Text('app.see_all'.tr()),
            ),
          ],
        ),
        ...applications.map((a) => ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(a.applicantFullName),
              subtitle:
                  Text('${a.applicationNumber} · ${a.applyingForClass ?? ''}'),
              trailing: _StatusBadge(status: a.status),
              onTap: () =>
                  context.push('/school-admin/admissions/${a.id}'),
            )),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    final (color, bg) = _colors(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'admissions.status.$status'.tr(),
        style: TextStyle(
            fontSize: 10, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }

  static (Color, Color) _colors(String s) => switch (s) {
        'accepted' => (
            Colors.green.shade700,
            Colors.green.shade50
          ),
        'rejected' => (Colors.red.shade700, Colors.red.shade50),
        'enrolled' => (Colors.teal.shade700, Colors.teal.shade50),
        'interview_scheduled' => (
            Colors.blue.shade700,
            Colors.blue.shade50
          ),
        'under_review' => (
            Colors.orange.shade700,
            Colors.orange.shade50
          ),
        'waitlisted' => (
            Colors.purple.shade700,
            Colors.purple.shade50
          ),
        _ => (Colors.grey.shade700, Colors.grey.shade100),
      };
}
