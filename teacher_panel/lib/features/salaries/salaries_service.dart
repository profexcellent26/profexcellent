import '../../core/services/api_client.dart';

class SalariesService {
  SalariesService(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> fetch() => _api.getJson('/api/teacher/salaries');
}
