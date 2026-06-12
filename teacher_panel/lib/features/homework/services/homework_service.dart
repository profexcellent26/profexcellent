import '../../../core/services/api_client.dart';

class HomeworkService {
  HomeworkService(this._api);
  final ApiClient _api;

  Future<List<dynamic>> list() async {
    final data = await _api.getJson('/api/teacher/homework');
    return (data['items'] as List<dynamic>?) ?? const [];
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) =>
      _api.postJson('/api/teacher/homework', data: body);
}
