import 'dart:convert';

import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/analytics/data/models/ai_chat_message_model.dart';
import 'package:profexcellent/features/shared/analytics/data/models/analytics_overview_model.dart';
import 'package:profexcellent/features/shared/analytics/data/models/analytics_report_model.dart';

class AnalyticsRepositoryException implements Exception {
  AnalyticsRepositoryException(this.messageKey);
  final String messageKey;
}

class AnalyticsReportsPage {
  const AnalyticsReportsPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
  });

  final List<AnalyticsReportModel> items;
  final int currentPage;
  final int lastPage;
}

class AnalyticsRepository {
  static const _base = 'api/analytics/';

  Map<String, dynamic> _decode(String body, int statusCode) {
    Map<String, dynamic> map = {};
    try {
      map = jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {}

    if (statusCode >= 400) {
      throw AnalyticsRepositoryException(
        map['message_key']?.toString() ?? 'app.error.generic',
      );
    }
    return map;
  }

  Future<AnalyticsOverviewModel> loadOverview(String schoolId) async {
    final res = await httpGetWithToken('${_base}overview?school_id=$schoolId');
    final data = _decode(res.body, res.statusCode);
    final payload = data['data'] is Map ? data['data'] : data;
    return AnalyticsOverviewModel.fromJson(
      Map<String, dynamic>.from((payload as Map?) ?? const {}),
    );
  }

  Future<AnalyticsReportsPage> loadReports(
    String schoolId, {
    int page = 1,
    String? status,
  }) async {
    final query = StringBuffer('school_id=$schoolId&page=$page');
    if (status != null && status.isNotEmpty) query.write('&status=$status');

    final res = await httpGetWithToken('${_base}reports?${query.toString()}');
    final data = _decode(res.body, res.statusCode);
    final list = data['data'] is List ? data['data'] as List : const [];
    return AnalyticsReportsPage(
      items: list
          .whereType<Map>()
          .map((e) =>
              AnalyticsReportModel.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      currentPage: int.tryParse('${data['current_page'] ?? page}') ?? page,
      lastPage: int.tryParse('${data['last_page'] ?? page}') ?? page,
    );
  }

  Future<AnalyticsReportModel> loadReportDetail(String reportId) async {
    final res = await httpGetWithToken('${_base}reports/$reportId');
    final data = _decode(res.body, res.statusCode);
    final payload = data['data'] is Map ? data['data'] : data;
    return AnalyticsReportModel.fromJson(
      Map<String, dynamic>.from((payload as Map?) ?? const {}),
    );
  }

  Future<String> createReport({
    required String schoolId,
    required String periodType,
    String? customStartDate,
    String? customEndDate,
    List<String> focusAreas = const [],
  }) async {
    final res = await httpPostWithToken('${_base}reports/generate', {
      'school_id': schoolId,
      'period_type': periodType,
      if (customStartDate != null) 'custom_start_date': customStartDate,
      if (customEndDate != null) 'custom_end_date': customEndDate,
      'focus_areas': focusAreas,
    });
    final data = _decode(res.body, res.statusCode);
    final reportId = '${data['report_id'] ?? data['id'] ?? ''}';
    if (reportId.isEmpty) {
      throw AnalyticsRepositoryException('analytics.generation.failed');
    }
    return reportId;
  }

  Future<List<AiChatMessageModel>> loadChatMessages(String schoolId) async {
    final res =
        await httpGetWithToken('${_base}chat/messages?school_id=$schoolId');
    final data = _decode(res.body, res.statusCode);
    final list = data['data'] is List ? data['data'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => AiChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AiChatMessageModel> sendMessage({
    required String schoolId,
    required String message,
    String? reportId,
  }) async {
    final res = await httpPostWithToken('${_base}chat/send', {
      'school_id': schoolId,
      'message': message,
      if (reportId != null && reportId.isNotEmpty) 'report_id': reportId,
    });
    final data = _decode(res.body, res.statusCode);
    final payload = data['data'] is Map ? data['data'] : data;
    return AiChatMessageModel.fromJson(
      Map<String, dynamic>.from((payload as Map?) ?? const {}),
    );
  }

  Future<List<String>> loadPromptSuggestions(String schoolId) async {
    final res =
        await httpGetWithToken('${_base}chat/suggestions?school_id=$schoolId');
    final data = _decode(res.body, res.statusCode);
    final list = data['data'] is List ? data['data'] as List : const [];
    return list.map((e) => '$e').toList();
  }
}
