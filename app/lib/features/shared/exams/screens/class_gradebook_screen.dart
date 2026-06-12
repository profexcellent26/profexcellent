import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';

class ClassGradebookScreen extends StatefulWidget {
  const ClassGradebookScreen({
    super.key,
    required this.classId,
  });

  final String classId;

  @override
  State<ClassGradebookScreen> createState() => _ClassGradebookScreenState();
}

class _ClassGradebookScreenState extends State<ClassGradebookScreen> {
  String? _periodId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ep = context.read<ExamProvider>();
      await ep.loadPeriods();
      if (ep.periods.isNotEmpty) {
        _periodId = ep.periods.firstWhere(
          (p) => p.isActive,
          orElse: () => ep.periods.first,
        ).id;
      }
      await _load();
    });
  }

  Future<void> _load() async {
    final ep = context.read<ExamProvider>();
    await ep.loadClassGradebook(widget.classId, periodId: _periodId);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<ExamProvider>();
    final ov = ep.classGradebook;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text('gradebook.class.title'.tr())),
      body: ep.state == ExamUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.table)
          : ov == null
              ? Center(child: Text((ep.errorKey ?? 'app.error.generic').tr()))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    children: [
                      if (ep.periods.isNotEmpty)
                        DropdownButtonFormField<String>(
                          value: _periodId,
                          decoration: InputDecoration(
                            labelText: 'exams.form.period'.tr(),
                            border: OutlineInputBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadius.medium),
                            ),
                          ),
                          items: ep.periods
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p.id,
                                  child: Text(p.name),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            setState(() => _periodId = v);
                            _load();
                          },
                        ),
                      ProfButton(
                        label: 'periods.add'.tr(),
                        variant: ProfButtonVariant.secondary,
                        onPressed: () async {
                          if (_periodId != null) {
                            await ep.computeGradebook(
                              widget.classId,
                              _periodId!,
                            );
                            await _load();
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'gradebook.class.pass_rate'.tr(),
                              value: '${ov.passRate.toStringAsFixed(0)}%',
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StatCard(
                              label: 'gradebook.average'.tr(),
                              value: ov.classAverage.toStringAsFixed(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'gradebook.class.highest'.tr(),
                              value: ov.highest.toStringAsFixed(1),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _StatCard(
                              label: 'gradebook.class.lowest'.tr(),
                              value: ov.lowest.toStringAsFixed(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      ProfButton(
                        label: 'gradebook.export_pdf'.tr(),
                        onPressed: () async {
                          try {
                            await ep.exportClassGradebookPdf(
                              widget.classId,
                              periodId: _periodId,
                            );
                            if (context.mounted) {
                              ProfSnackbar.show(
                                context,
                                variant: ProfSnackbarVariant.success,
                                message: 'attendance.export_opened'.tr(),
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ProfSnackbar.show(
                                context,
                                variant: ProfSnackbarVariant.error,
                                message: (ep.errorKey ?? 'app.error.generic').tr(),
                              );
                            }
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'gradebook.class.title'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color: scheme.onSurface,
                          size: 16,
                          weight: FontWeight.w700,
                        ),
                      ),
                      if (ov.rows.isEmpty)
                        ProfEmptyState(
                          icon: Icons.table_rows_outlined,
                          title: 'gradebook.empty'.tr(),
                          subtitle: 'app.empty.subtitle'.tr(),
                        )
                      else
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: DataTable(
                            columns: [
                              DataColumn(label: Text('gradebook.rank'.tr())),
                              DataColumn(label: Text('students.title'.tr())),
                              ...ov.subjectPerformance.keys.map(
                                (k) => DataColumn(label: Text(k)),
                              ),
                              DataColumn(label: Text('gradebook.average'.tr())),
                            ],
                            rows: [
                              for (final r in ov.rows)
                                DataRow(
                                  cells: [
                                    DataCell(Text('${r.rank}')),
                                    DataCell(Text(r.fullName)),
                                    ...ov.subjectPerformance.keys.map(
                                      (k) => DataCell(
                                        Text(
                                          (r.subjectAverages[k] ?? 0)
                                              .toStringAsFixed(1),
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(r.overallAverage.toStringAsFixed(1)),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      if (ov.subjectPerformance.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.lg),
                        SizedBox(
                          height: 200,
                          child: BarChart(
                            BarChartData(
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (v, m) {
                                      final keys = ov.subjectPerformance.keys
                                          .toList();
                                      final i = v.toInt();
                                      if (i < 0 || i >= keys.length) {
                                        return const SizedBox.shrink();
                                      }
                                      return Text(
                                        keys[i].length > 8
                                            ? '${keys[i].substring(0, 8)}…'
                                            : keys[i],
                                        style: AppTextStyles.forLocale(
                                          context,
                                          color: scheme.onSurface,
                                          size: 10,
                                          weight: FontWeight.w500,
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barGroups: [
                                for (var i = 0;
                                    i < ov.subjectPerformance.length;
                                    i++)
                                  BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: ov.subjectPerformance.values
                                            .elementAt(i),
                                        color: AppColors.primary,
                                        width: 16,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.elevated,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTextStyles.forLocale(
              context,
              color: AppColors.primary,
              size: 22,
              weight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.7),
              size: 12,
              weight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
