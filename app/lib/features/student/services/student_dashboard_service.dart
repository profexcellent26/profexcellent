import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';
import 'package:profexcellent/locator.dart';

class StudentDashboardService {
  StudentDashboardService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<DashboardSummaryModel> getDashboardSummary() async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/dashboard/summary');
    final raw = res.data;
    if (raw is! Map) {
      throw StateError('dashboard_invalid_response');
    }
    final envelope = Map<String, dynamic>.from(raw);
    if (envelope['success'] != true) {
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: envelope['message']?.toString(),
      );
    }
    final inner = envelope['data'];
    if (inner is! Map) {
      throw StateError('dashboard_missing_data');
    }
    return DashboardSummaryModel.fromJson(Map<String, dynamic>.from(inner));
  }
}
