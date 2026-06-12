import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/admin/super_admin/providers/super_admin_provider.dart';

class RevenueScreen extends StatefulWidget {
  const RevenueScreen({super.key});

  @override
  State<RevenueScreen> createState() => _RevenueScreenState();
}

class _RevenueScreenState extends State<RevenueScreen> {
  int _year = DateTime.now().year;
  int _month = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() =>
      context.read<SuperAdminProvider>().loadRevenue(_year, _month);

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SuperAdminProvider>();
    final rev = prov.revenue;

    return Scaffold(
      appBar: AppBar(
        title: Text('super_admin.revenue.title'.tr()),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => _showYearMonthPicker(),
            child: Text('$_month/$_year'),
          ),
        ],
      ),
      body: prov.state == SuperAdminUiState.loading && rev == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () async => _load(),
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  if (rev != null) ...[
                    // KPI cards
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _KpiCard(
                            label: 'super_admin.revenue.mrr'.tr(),
                            value:
                                '${rev.mrr.toStringAsFixed(0)} MAD',
                            color: AppColors.success,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _KpiCard(
                            label: 'super_admin.revenue.arr'.tr(),
                            value:
                                '${rev.arr.toStringAsFixed(0)} MAD',
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _KpiCard(
                            label: 'super_admin.revenue.churn'.tr(),
                            value: '${rev.churnRate.toStringAsFixed(1)}%',
                            color: AppColors.error,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _KpiCard(
                            label: 'super_admin.revenue.growth'.tr(),
                            value:
                                '+${rev.growthRate.toStringAsFixed(1)}%',
                            color: AppColors.success,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Monthly line chart
                    Text(
                      'super_admin.revenue.title'.tr(),
                      style: AppTextStyles.forLocale(
                        context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 15,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _MonthlyLineChart(
                        breakdown: rev.monthlyBreakdown),
                    const SizedBox(height: AppSpacing.md),

                    // Revenue by plan bar chart
                    if (rev.revenueByPlan.isNotEmpty) ...[
                      Text(
                        'super_admin.plans.title'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          color:
                              Theme.of(context).colorScheme.onSurface,
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ProfCard(
                        child: Column(
                          children: rev.revenueByPlan.map((r) {
                            final revenue = double.tryParse(
                                    '${r['revenue'] ?? 0}') ??
                                0;
                            final maxRev = rev.revenueByPlan.fold<double>(
                                0,
                                (m, x) =>
                                    (double.tryParse('${x['revenue'] ?? 0}') ??
                                        0) >
                                    m
                                        ? (double.tryParse(
                                                '${x['revenue'] ?? 0}') ??
                                            0)
                                        : m);
                            final ratio =
                                maxRev > 0 ? revenue / maxRev : 0.0;
                            return Padding(
                              padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 70,
                                    child: Text(
                                      '${r['plan_name'] ?? ''}',
                                      style: AppTextStyles.forLocale(
                                        context,
                                        color: AppColors.outlineLight,
                                        size: 12,
                                        weight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: LinearProgressIndicator(
                                      value: ratio,
                                      backgroundColor:
                                          AppColors.outlineLight,
                                      valueColor:
                                          const AlwaysStoppedAnimation(
                                              AppColors.primary),
                                      minHeight: 16,
                                      borderRadius:
                                          BorderRadius.circular(4),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Text(
                                    revenue.toStringAsFixed(0),
                                    style: AppTextStyles.forLocale(
                                      context,
                                      color: AppColors.outlineLight,
                                      size: 11,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
    );
  }

  Future<void> _showYearMonthPicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_year, _month),
      firstDate: DateTime(2022),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _year = picked.year;
        _month = picked.month;
      });
      _load();
    }
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
  });
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      child: ProfCard(
        variant: ProfCardVariant.elevated,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: AppTextStyles.forLocale(
                context,
                color: color,
                size: 16,
                weight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: AppTextStyles.forLocale(
                context,
                color: AppColors.outlineLight,
                size: 11,
                weight: FontWeight.w400,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyLineChart extends StatelessWidget {
  const _MonthlyLineChart({required this.breakdown});
  final List<Map<String, dynamic>> breakdown;

  @override
  Widget build(BuildContext context) {
    if (breakdown.isEmpty) return const SizedBox.shrink();

    final spots = <FlSpot>[];
    for (int i = 0; i < breakdown.length; i++) {
      final rev =
          double.tryParse('${breakdown[i]['revenue'] ?? 0}') ?? 0;
      spots.add(FlSpot(i.toDouble(), rev));
    }

    return ProfCard(
      child: SizedBox(
        height: 180,
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                color: AppColors.outlineLight,
                strokeWidth: 1,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              rightTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              topTitles: const AxisTitles(
                sideTitles: SideTitles(showTitles: false),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final i = v.toInt();
                    if (i < 0 || i >= breakdown.length) {
                      return const SizedBox.shrink();
                    }
                    return Text(
                      '${breakdown[i]['month'] ?? ''}',
                      style: const TextStyle(fontSize: 9),
                    );
                  },
                  reservedSize: 20,
                ),
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                color: AppColors.primary,
                barWidth: 3,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  color: AppColors.primary.withValues(alpha: 0.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
