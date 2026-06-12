class AnalyticsKpiModel {
  const AnalyticsKpiModel({
    required this.studentsCount,
    required this.teachersCount,
    required this.attendanceRate,
    required this.examsAverage,
    required this.feesCollectionRate,
    required this.activeRisksCount,
  });

  final int studentsCount;
  final int teachersCount;
  final double attendanceRate;
  final double examsAverage;
  final double feesCollectionRate;
  final int activeRisksCount;

  factory AnalyticsKpiModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsKpiModel(
      studentsCount: int.tryParse('${json['students_count'] ?? 0}') ?? 0,
      teachersCount: int.tryParse('${json['teachers_count'] ?? 0}') ?? 0,
      attendanceRate: double.tryParse('${json['attendance_rate'] ?? 0}') ?? 0,
      examsAverage: double.tryParse('${json['exams_average'] ?? 0}') ?? 0,
      feesCollectionRate:
          double.tryParse('${json['fees_collection_rate'] ?? 0}') ?? 0,
      activeRisksCount: int.tryParse('${json['active_risks_count'] ?? 0}') ?? 0,
    );
  }
}

class AnalyticsTrendPointModel {
  const AnalyticsTrendPointModel({
    required this.label,
    required this.value,
  });

  final String label;
  final double value;

  factory AnalyticsTrendPointModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsTrendPointModel(
      label: '${json['label'] ?? ''}',
      value: double.tryParse('${json['value'] ?? 0}') ?? 0,
    );
  }
}

class AnalyticsRiskModel {
  const AnalyticsRiskModel({
    required this.id,
    required this.title,
    required this.severity,
    required this.affectedCount,
    required this.description,
  });

  final String id;
  final String title;
  final String severity;
  final int affectedCount;
  final String description;

  factory AnalyticsRiskModel.fromJson(Map<String, dynamic> json) {
    return AnalyticsRiskModel(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      severity: '${json['severity'] ?? 'low'}',
      affectedCount: int.tryParse('${json['affected_count'] ?? 0}') ?? 0,
      description: '${json['description'] ?? ''}',
    );
  }
}

class AnalyticsOverviewModel {
  const AnalyticsOverviewModel({
    required this.kpis,
    required this.attendanceTrend,
    required this.examsTrend,
    required this.feesTrend,
    required this.risks,
    required this.generatedAt,
  });

  final AnalyticsKpiModel kpis;
  final List<AnalyticsTrendPointModel> attendanceTrend;
  final List<AnalyticsTrendPointModel> examsTrend;
  final List<AnalyticsTrendPointModel> feesTrend;
  final List<AnalyticsRiskModel> risks;
  final DateTime generatedAt;

  factory AnalyticsOverviewModel.fromJson(Map<String, dynamic> json) {
    List<AnalyticsTrendPointModel> parseTrend(dynamic value) {
      if (value is! List) return const [];
      return value
          .whereType<Map>()
          .map((e) => AnalyticsTrendPointModel.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList();
    }

    final risksRaw = json['risks'];
    final parsedRisks = risksRaw is List
        ? risksRaw
            .whereType<Map>()
            .map((e) => AnalyticsRiskModel.fromJson(
                  Map<String, dynamic>.from(e),
                ))
            .toList()
        : const <AnalyticsRiskModel>[];

    return AnalyticsOverviewModel(
      kpis: AnalyticsKpiModel.fromJson(
        Map<String, dynamic>.from((json['kpis'] as Map?) ?? const {}),
      ),
      attendanceTrend: parseTrend(json['attendance_trend']),
      examsTrend: parseTrend(json['exams_trend']),
      feesTrend: parseTrend(json['fees_trend']),
      risks: parsedRisks,
      generatedAt:
          DateTime.tryParse('${json['generated_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}
