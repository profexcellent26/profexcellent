class RevenueStatsModel {
  const RevenueStatsModel({
    required this.mrr,
    required this.arr,
    required this.churnRate,
    required this.growthRate,
    required this.monthlyBreakdown,
    required this.revenueByPlan,
  });

  final double mrr;
  final double arr;
  final double churnRate;
  final double growthRate;
  final List<Map<String, dynamic>> monthlyBreakdown;
  final List<Map<String, dynamic>> revenueByPlan;

  factory RevenueStatsModel.fromJson(Map<String, dynamic> j) {
    return RevenueStatsModel(
      mrr: double.tryParse('${j['mrr'] ?? 0}') ?? 0,
      arr: double.tryParse('${j['arr'] ?? 0}') ?? 0,
      churnRate: double.tryParse('${j['churn_rate'] ?? 0}') ?? 0,
      growthRate: double.tryParse('${j['growth_rate'] ?? 0}') ?? 0,
      monthlyBreakdown: (j['monthly_breakdown'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      revenueByPlan: (j['revenue_by_plan'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
    );
  }
}
