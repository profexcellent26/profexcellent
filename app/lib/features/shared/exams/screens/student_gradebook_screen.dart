import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/data/models/gradebook_summary_model.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';

class StudentGradebookScreen extends StatefulWidget {
  const StudentGradebookScreen({
    super.key,
    this.studentId,
  });

  final String? studentId;

  @override
  State<StudentGradebookScreen> createState() => _StudentGradebookScreenState();
}

class _StudentGradebookScreenState extends State<StudentGradebookScreen> {
  int _periodIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ep = context.read<ExamProvider>();
      await ep.loadPeriods();
      await ep.loadUpcomingExams(
        context.read<AuthProvider>().user?.schoolId ?? '',
      );
      await _load();
    });
  }

  Future<void> _load() async {
    final ep = context.read<ExamProvider>();
    final auth = context.read<AuthProvider>().user;
    final sid = widget.studentId ?? auth?.id ?? '';
    if (sid.isEmpty) return;
    final periods = ep.periods;
    final pid = periods.isNotEmpty && _periodIndex < periods.length
        ? periods[_periodIndex].id
        : null;
    await ep.loadStudentGradebook(sid, periodId: pid);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<ExamProvider>();
    final gb = ep.studentGradebook;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('gradebook.title'.tr())),
      body: ep.state == ExamUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : gb == null
              ? Center(child: Text((ep.errorKey ?? 'app.error.generic').tr()))
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    if (ep.periods.isNotEmpty)
                      SizedBox(
                        height: 44,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: ep.periods.length,
                          itemBuilder: (context, i) {
                            final p = ep.periods[i];
                            final sel = i == _periodIndex;
                            return Padding(
                              padding:
                                  const EdgeInsets.only(right: AppSpacing.xs),
                              child: ChoiceChip(
                                label: Text(p.name),
                                selected: sel,
                                onSelected: (_) {
                                  setState(() => _periodIndex = i);
                                  _load();
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ProfCard(
                      variant: ProfCardVariant.elevated,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            gb.overallAverage.toStringAsFixed(1),
                            style: AppTextStyles.forLocale(
                              context,
                              color: AppColors.primary,
                              size: 40,
                              weight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'gradebook.overall'.tr(),
                            style: AppTextStyles.forLocale(
                              context,
                              color: scheme.onSurface.withValues(alpha: 0.7),
                              size: 14,
                              weight: FontWeight.w500,
                            ),
                          ),
                          if (gb.rankText.isNotEmpty)
                            Text(
                              '${'gradebook.rank'.tr()}: ${gb.rankText}',
                              style: AppTextStyles.forLocale(
                                context,
                                color: scheme.onSurface,
                                size: 13,
                                weight: FontWeight.w500,
                              ),
                            ),
                          Text(
                            gb.trend == 'up'
                                ? 'gradebook.trend.up'.tr()
                                : gb.trend == 'down'
                                    ? 'gradebook.trend.down'.tr()
                                    : 'gradebook.trend.stable'.tr(),
                            style: AppTextStyles.forLocale(
                              context,
                              color: AppColors.secondary,
                              size: 13,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'gradebook.title'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: scheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (gb.subjects.isEmpty)
                      ProfEmptyState(
                        icon: Icons.bar_chart_outlined,
                        title: 'gradebook.empty'.tr(),
                        subtitle: 'app.empty.subtitle'.tr(),
                      )
                    else
                      ...gb.subjects.map((s) => _SubjectTile(line: s)),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'gradebook.upcoming_exams'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: scheme.onSurface,
                        size: 16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    if (ep.upcoming.isEmpty)
                      Text(
                        'app.empty.subtitle'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface.withValues(alpha: 0.65),
                          size: 13,
                          weight: FontWeight.w400,
                        ),
                      )
                    else
                      ...ep.upcoming.take(4).map(
                            (e) => ListTile(
                              title: Text(e.name),
                              subtitle: Text(e.date),
                            ),
                          ),
                  ],
                ),
    );
  }
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({required this.line});

  final GradebookSubjectLineModel line;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  line.subjectName,
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface,
                    size: 15,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              ProfCard(
                variant: ProfCardVariant.bordered,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  line.average.toStringAsFixed(1),
                  style: AppTextStyles.forLocale(
                    context,
                    color: AppColors.primary,
                    size: 14,
                    weight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (line.label.isNotEmpty)
            Text(
              line.label,
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.65),
                size: 12,
                weight: FontWeight.w500,
              ),
            ),
          if (line.examScores.isNotEmpty)
            SizedBox(
              height: 64,
              child: LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < line.examScores.length; i++)
                          FlSpot(i.toDouble(), line.examScores[i]),
                      ],
                      isCurved: true,
                      color: AppColors.secondary,
                      barWidth: 3,
                      dotData: const FlDotData(show: true),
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
