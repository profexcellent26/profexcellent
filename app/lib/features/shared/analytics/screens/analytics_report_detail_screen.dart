import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/analytics/widgets/ai_generation_progress_widget.dart';

class AnalyticsReportDetailScreen extends StatefulWidget {
  const AnalyticsReportDetailScreen({
    super.key,
    required this.reportId,
  });

  final String reportId;

  @override
  State<AnalyticsReportDetailScreen> createState() =>
      _AnalyticsReportDetailScreenState();
}

class _AnalyticsReportDetailScreenState
    extends State<AnalyticsReportDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AnalyticsProvider>().loadReportDetail(widget.reportId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AnalyticsProvider>();
    final report = prov.selectedReport;

    return Scaffold(
      appBar: AppBar(
        title: Text('analytics.report.detail'.tr()),
      ),
      body: prov.state == AnalyticsUiState.loading && report == null
          ? const ProfSkeletonLoader()
          : report == null
              ? ProfEmptyState(
                  icon: Icons.auto_awesome_outlined,
                  title: 'analytics.report.detail'.tr(),
                  subtitle: 'analytics.empty'.tr(),
                )
              : RefreshIndicator(
                  onRefresh: () => context
                      .read<AnalyticsProvider>()
                      .loadReportDetail(widget.reportId),
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      ProfCard(
                        variant: ProfCardVariant.elevated,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              report.title,
                              style: AppTextStyles.forLocale(
                                context,
                                color: Theme.of(context).colorScheme.onSurface,
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                _StatusBadge(status: report.status),
                                const SizedBox(width: 8),
                                Text(
                                  report.periodLabel,
                                  style: AppTextStyles.forLocale(
                                    context,
                                    color: AppColors.outlineLight,
                                    size: 12,
                                    weight: FontWeight.w400,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (report.isGenerating) ...[
                        AiGenerationProgressWidget(
                            progress: prov.generationProgress),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      if (report.summaryMarkdown.isEmpty && report.isReady)
                        ProfEmptyState(
                          icon: Icons.notes_outlined,
                          title: 'analytics.report.summary'.tr(),
                          subtitle: 'analytics.empty'.tr(),
                        )
                      else
                        ProfCard(
                          child: MarkdownBody(
                            data: report.summaryMarkdown,
                            selectable: true,
                            styleSheet: MarkdownStyleSheet(
                              p: AppTextStyles.forLocale(
                                context,
                                color: Theme.of(context).colorScheme.onSurface,
                                size: 13,
                                weight: FontWeight.w400,
                              ),
                              h1: AppTextStyles.forLocale(
                                context,
                                color: const Color(0xFF4338CA),
                                size: 20,
                                weight: FontWeight.w800,
                              ),
                              h2: AppTextStyles.forLocale(
                                context,
                                color: const Color(0xFF4338CA),
                                size: 16,
                                weight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'analytics.report.recommendations'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: Theme.of(context).colorScheme.onSurface,
                          size: 14,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (report.recommendations.isEmpty)
                        ProfEmptyState(
                          icon: Icons.tips_and_updates_outlined,
                          title: 'analytics.report.recommendations'.tr(),
                          subtitle: 'analytics.empty'.tr(),
                        )
                      else
                        ...report.recommendations.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: ProfCard(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Padding(
                                    padding: EdgeInsets.only(top: 1),
                                    child: Icon(
                                      Icons.bolt_rounded,
                                      color: Color(0xFF4F46E5),
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item,
                                      style: AppTextStyles.forLocale(
                                        context,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                        size: 13,
                                        weight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});
  final String status;

  Color get color {
    return switch (status) {
      'ready' => AppColors.success,
      'failed' => AppColors.error,
      _ => const Color(0xFF4F46E5),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(
        'analytics.report.status.$status'.tr(),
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
