import '../../../core/services/api_client.dart';

class DashboardService {
  DashboardService(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> summary() => _api.getJson('/api/teacher/dashboard/summary');
}
