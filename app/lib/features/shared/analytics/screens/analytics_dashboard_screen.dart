import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/analytics/data/models/analytics_overview_model.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/analytics/widgets/ai_generation_progress_widget.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';

class AnalyticsDashboardScreen extends StatefulWidget {
  const AnalyticsDashboardScreen({super.key});

  @override
  State<AnalyticsDashboardScreen> createState() =>
      _AnalyticsDashboardScreenState();
}

class _AnalyticsDashboardScreenState extends State<AnalyticsDashboardScreen> {
  final _scrollCtrl = ScrollController();
  String _statusFilter = '';

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _loadAll(refresh: true));
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool refresh = false}) async {
    final schoolId = context.read<AuthProvider>().user?.schoolId ?? '';
    if (schoolId.isEmpty) return;
    final prov = context.read<AnalyticsProvider>();
    await Future.wait([
      prov.loadOverview(schoolId),
      prov.loadReports(schoolId, refresh: refresh, status: _statusFilter),
      prov.loadPromptSuggestions(schoolId),
    ]);
  }

  void _onScroll() {
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 200) {
      final schoolId = context.read<AuthProvider>().user?.schoolId ?? '';
      context
          .read<AnalyticsProvider>()
          .loadReports(schoolId, status: _statusFilter);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AnalyticsProvider>();
    final ov = prov.overview;

    return Scaffold(
      appBar: AppBar(
        title: Text('analytics.title'.tr()),
        actions: [
          IconButton(
            onPressed: () => context.push('/school-admin/analytics/chat'),
            icon: const Icon(Icons.auto_awesome_outlined),
            tooltip: 'analytics.chat.title'.tr(),
          ),
        ],
      ),
      body: prov.state == AnalyticsUiState.loading && ov == null
          ? const ProfSkeletonLoader()
          : RefreshIndicator(
              onRefresh: () => _loadAll(refresh: true),
              child: ListView(
                controller: _scrollCtrl,
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (prov.isGeneratingReport)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: AiGenerationProgressWidget(
                        progress: prov.generationProgress,
                      ),
                    ),
                  _buildHero(context),
                  const SizedBox(height: AppSpacing.md),
                  if (ov != null) ...[
                    _KpisGrid(overview: ov),
                    const SizedBox(height: AppSpacing.md),
                    _TrendSection(overview: ov),
                    const SizedBox(height: AppSpacing.md),
                    _RiskSection(overview: ov),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _buildReportHeader(context),
                  const SizedBox(height: AppSpacing.sm),
                  _ReportFilters(
                    value: _statusFilter,
                    onChanged: (v) async {
                      setState(() => _statusFilter = v);
                      final schoolId =
                          context.read<AuthProvider>().user?.schoolId ?? '';
                      await context.read<AnalyticsProvider>().loadReports(
                            schoolId,
                            refresh: true,
                            status: _statusFilter,
                          );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _ReportsList(),
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        onPressed: _openGenerateSheet,
        icon: const Icon(Icons.auto_awesome),
        label: Text('analytics.generate.cta'.tr()),
      ),
    );
  }

  Widget _buildHero(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF6366F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: const Text('✨', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'analytics.hero.title'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Colors.white,
                    size: 16,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'analytics.hero.subtitle'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Colors.white.withValues(alpha: 0.9),
                    size: 12,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'analytics.reports.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 15,
            weight: FontWeight.w700,
          ),
        ),
        TextButton.icon(
          onPressed: () => context.push('/school-admin/analytics/chat'),
          icon: const Icon(Icons.chat_bubble_outline, size: 16),
          label: Text('analytics.chat.title'.tr()),
        ),
      ],
    );
  }

  Future<void> _openGenerateSheet() async {
    final authProvider = context.read<AuthProvider>();
    final analyticsProvider = context.read<AnalyticsProvider>();
    final result = await showModalBottomSheet<_GeneratePayload>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _GenerateReportBottomSheet(),
    );
    if (result == null) return;

    final schoolId = authProvider.user?.schoolId ?? '';
    await analyticsProvider.generateReport(
      schoolId: schoolId,
      periodType: result.periodType,
      customStartDate: result.customStartDate,
      customEndDate: result.customEndDate,
      focusAreas: result.focusAreas,
    );
    if (!mounted) return;
    if (analyticsProvider.error != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: analyticsProvider.error!.tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.info,
        message: 'analytics.generation.started'.tr(),
      );
    }
  }
}

class _KpisGrid extends StatelessWidget {
  const _KpisGrid({required this.overview});
  final AnalyticsOverviewModel overview;

  @override
  Widget build(BuildContext context) {
    final data = [
      (
        Icons.groups_2_outlined,
        'analytics.kpi.students',
        '${overview.kpis.studentsCount}',
        const Color(0xFF4F46E5)
      ),
      (
        Icons.person_pin_outlined,
        'analytics.kpi.teachers',
        '${overview.kpis.teachersCount}',
        const Color(0xFF6366F1)
      ),
      (
        Icons.how_to_reg_outlined,
        'analytics.kpi.attendance',
        '${overview.kpis.attendanceRate.toStringAsFixed(1)}%',
        Colors.green
      ),
      (
        Icons.auto_graph_outlined,
        'analytics.kpi.exams',
        '${overview.kpis.examsAverage.toStringAsFixed(1)}%',
        Colors.orange
      ),
      (
        Icons.payments_outlined,
        'analytics.kpi.fees',
        '${overview.kpis.feesCollectionRate.toStringAsFixed(1)}%',
        Colors.teal
      ),
      (
        Icons.warning_amber_rounded,
        'analytics.kpi.risks',
        '${overview.kpis.activeRisksCount}',
        Colors.red
      ),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: data.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.45,
      ),
      itemBuilder: (_, i) {
        final item = data[i];
        return ProfCard(
          variant: ProfCardVariant.elevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(item.$1, color: item.$4),
              const SizedBox(height: 4),
              Text(
                item.$3,
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 16,
                  weight: FontWeight.w800,
                ),
              ),
              Text(
                item.$2.tr(),
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.outlineLight,
                  size: 11,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.overview});
  final AnalyticsOverviewModel overview;

  @override
  Widget build(BuildContext context) {
    final spots = overview.attendanceTrend
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value.value))
        .toList();
    return ProfCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'analytics.trend.title'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 180,
            child: spots.isEmpty
                ? Center(
                    child: Text(
                      'analytics.empty'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: AppColors.outlineLight,
                        size: 12,
                        weight: FontWeight.w400,
                      ),
                    ),
                  )
                : LineChart(
                    LineChartData(
                      gridData: FlGridData(
                        show: true,
                        getDrawingHorizontalLine: (_) => const FlLine(
                            color: Color(0xFFE5E7EB), strokeWidth: 1),
                        drawVerticalLine: false,
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: const FlTitlesData(show: false),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => const Color(0xFF1F2937),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          barWidth: 3,
                          gradient: const LinearGradient(
                            colors: [Color(0xFF4F46E5), Color(0xFF818CF8)],
                          ),
                          dotData: const FlDotData(show: false),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [
                                const Color(0xFF4F46E5).withValues(alpha: 0.2),
                                const Color(0xFF4F46E5).withValues(alpha: 0.02),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _RiskSection extends StatelessWidget {
  const _RiskSection({required this.overview});
  final AnalyticsOverviewModel overview;

  Color _severityColor(String severity) {
    switch (severity) {
      case 'high':
        return AppColors.error;
      case 'medium':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (overview.risks.isEmpty) {
      return ProfEmptyState(
        icon: Icons.verified_outlined,
        title: 'analytics.risks.title'.tr(),
        subtitle: 'analytics.risks.empty'.tr(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'analytics.risks.title'.tr(),
          style: AppTextStyles.forLocale(
            context,
            color: Theme.of(context).colorScheme.onSurface,
            size: 14,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...overview.risks.map((risk) {
          final color = _severityColor(risk.severity);
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ProfCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          risk.title,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _Badge(
                        label: 'analytics.risks.${risk.severity}'.tr(),
                        color: color,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    risk.description,
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.outlineLight,
                      size: 12,
                      weight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _ReportFilters extends StatelessWidget {
  const _ReportFilters({
    required this.value,
    required this.onChanged,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final statuses = [
      ('', 'app.all'),
      ('queued', 'analytics.report.status.queued'),
      ('processing', 'analytics.report.status.processing'),
      ('ready', 'analytics.report.status.ready'),
      ('failed', 'analytics.report.status.failed'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: statuses.map((s) {
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(s.$2.tr()),
              selected: value == s.$1,
              onSelected: (_) => onChanged(s.$1),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ReportsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AnalyticsProvider>();
    final reports = prov.reports;

    if (reports.isEmpty) {
      return ProfEmptyState(
        icon: Icons.auto_awesome_outlined,
        title: 'analytics.reports.title'.tr(),
        subtitle: 'analytics.reports.empty'.tr(),
      );
    }

    return Column(
      children: [
        ...reports.map((r) {
          final color = switch (r.status) {
            'ready' => AppColors.success,
            'failed' => AppColors.error,
            _ => const Color(0xFF4F46E5),
          };
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: ProfCard(
              variant: ProfCardVariant.elevated,
              onTap: () =>
                  context.push('/school-admin/analytics/reports/${r.id}'),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color.withValues(alpha: 0.14),
                    ),
                    alignment: Alignment.center,
                    child:
                        Icon(Icons.insights_outlined, color: color, size: 18),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.forLocale(
                            context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 13,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          r.periodLabel,
                          style: AppTextStyles.forLocale(
                            context,
                            color: AppColors.outlineLight,
                            size: 11,
                            weight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Badge(
                    label: 'analytics.report.status.${r.status}'.tr(),
                    color: color,
                  ),
                ],
              ),
            ),
          );
        }),
        if (prov.hasMoreReports)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE0E7FF),
              ),
              child: const Icon(Icons.more_horiz,
                  size: 16, color: Color(0xFF4F46E5)),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        label,
        style: AppTextStyles.forLocale(
          context,
          color: color,
          size: 11,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GeneratePayload {
  const _GeneratePayload({
    required this.periodType,
    this.customStartDate,
    this.customEndDate,
    required this.focusAreas,
  });

  final String periodType;
  final String? customStartDate;
  final String? customEndDate;
  final List<String> focusAreas;
}

class _GenerateReportBottomSheet extends StatefulWidget {
  const _GenerateReportBottomSheet();

  @override
  State<_GenerateReportBottomSheet> createState() =>
      _GenerateReportBottomSheetState();
}

class _GenerateReportBottomSheetState
    extends State<_GenerateReportBottomSheet> {
  String _period = 'monthly';
  DateTime? _start;
  DateTime? _end;
  final Set<String> _focus = {};

  @override
  Widget build(BuildContext context) {
    final focusOptions = [
      ('attendance', 'plans.feature.attendance'),
      ('exams', 'plans.feature.exams'),
      ('fees', 'plans.feature.fees'),
      ('admissions', 'plans.feature.admissions'),
      ('hr_payroll', 'plans.feature.hr'),
    ];
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'analytics.generate.title'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 16,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: 6,
            children: [
              ('weekly', 'analytics.period.weekly'),
              ('monthly', 'analytics.period.monthly'),
              ('quarterly', 'analytics.period.quarterly'),
              ('yearly', 'analytics.period.yearly'),
              ('custom', 'analytics.period.custom'),
            ].map((p) {
              return ChoiceChip(
                label: Text(p.$2.tr()),
                selected: _period == p.$1,
                onSelected: (_) => setState(() => _period = p.$1),
              );
            }).toList(),
          ),
          if (_period == 'custom') ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _start ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _start = picked);
                    },
                    child: Text(
                      _start == null
                          ? 'analytics.period.start'.tr()
                          : DateFormat('dd/MM/yyyy').format(_start!),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _end ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _end = picked);
                    },
                    child: Text(
                      _end == null
                          ? 'analytics.period.end'.tr()
                          : DateFormat('dd/MM/yyyy').format(_end!),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'analytics.generate.focus_areas'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 13,
              weight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: focusOptions.map((f) {
              final selected = _focus.contains(f.$1);
              return FilterChip(
                label: Text(f.$2.tr()),
                selected: selected,
                onSelected: (v) {
                  setState(() {
                    if (v) {
                      _focus.add(f.$1);
                    } else {
                      _focus.remove(f.$1);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF4F46E5),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(
                  context,
                  _GeneratePayload(
                    periodType: _period,
                    customStartDate: _start?.toIso8601String().split('T').first,
                    customEndDate: _end?.toIso8601String().split('T').first,
                    focusAreas: _focus.toList(),
                  ),
                );
              },
              icon: const Icon(Icons.auto_awesome),
              label: Text('analytics.generate.cta'.tr()),
            ),
          ),
        ],
      ),
    );
  }
}
