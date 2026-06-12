class AnalyticsReportModel {
  const AnalyticsReportModel({
    required this.id,
    required this.schoolId,
    required this.title,
    required this.periodLabel,
    required this.status,
    required this.summaryMarkdown,
    required this.recommendations,
    required this.metricsSnapshot,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String schoolId;
  final String title;
  final String periodLabel;
  final String status;
  final String summaryMarkdown;
  final List<String> recommendations;
  final Map<String, dynamic> metricsSnapshot;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isReady => status == 'ready';
  bool get isFailed => status == 'failed';
  bool get isGenerating => status == 'queued' || status == 'processing';

  factory AnalyticsReportModel.fromJson(Map<String, dynamic> json) {
    final rec = json['recommendations'];
    return AnalyticsReportModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      periodLabel: '${json['period_label'] ?? ''}',
      status: '${json['status'] ?? 'queued'}',
      summaryMarkdown: '${json['summary_markdown'] ?? ''}',
      recommendations:
          rec is List ? rec.map((e) => '$e').toList() : const <String>[],
      metricsSnapshot: Map<String, dynamic>.from(
        (json['metrics_snapshot'] as Map?) ?? const {},
      ),
      createdAt:
          DateTime.tryParse('${json['created_at'] ?? ''}') ?? DateTime.now(),
      updatedAt:
          DateTime.tryParse('${json['updated_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}
