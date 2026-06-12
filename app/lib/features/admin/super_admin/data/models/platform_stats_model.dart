class PlatformStatsModel {
  const PlatformStatsModel({
    required this.totalSchools,
    required this.activeSchools,
    required this.trialSchools,
    required this.expiringSoonCount,
    required this.mrr,
    required this.arr,
    required this.newSchoolsThisMonth,
    required this.revenueByPlan,
    required this.recentSignups,
    required this.expiringSubscriptions,
  });

  final int totalSchools;
  final int activeSchools;
  final int trialSchools;
  final int expiringSoonCount;
  final double mrr;
  final double arr;
  final int newSchoolsThisMonth;
  final List<Map<String, dynamic>> revenueByPlan;
  final List<Map<String, dynamic>> recentSignups;
  final List<Map<String, dynamic>> expiringSubscriptions;

  factory PlatformStatsModel.fromJson(Map<String, dynamic> j) {
    return PlatformStatsModel(
      totalSchools: int.tryParse('${j['total_schools'] ?? 0}') ?? 0,
      activeSchools: int.tryParse('${j['active_schools'] ?? 0}') ?? 0,
      trialSchools: int.tryParse('${j['trial_schools'] ?? 0}') ?? 0,
      expiringSoonCount:
          int.tryParse('${j['expiring_soon_count'] ?? 0}') ?? 0,
      mrr: double.tryParse('${j['mrr'] ?? 0}') ?? 0,
      arr: double.tryParse('${j['arr'] ?? 0}') ?? 0,
      newSchoolsThisMonth:
          int.tryParse('${j['new_schools_this_month'] ?? 0}') ?? 0,
      revenueByPlan: (j['revenue_by_plan'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      recentSignups: (j['recent_signups'] as List? ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      expiringSubscriptions:
          (j['expiring_subscriptions'] as List? ?? [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(),
    );
  }
}
