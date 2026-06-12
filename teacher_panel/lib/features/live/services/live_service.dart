import '../../../core/services/api_client.dart';

class LiveService {
  LiveService(this._api);
  final ApiClient _api;

  Future<List<dynamic>> list() async {
    final data = await _api.getJson('/api/teacher/live');
    return (data['items'] as List<dynamic>?) ?? const [];
  }

  Future<Map<String, dynamic>> schedule({
    required String title,
    required int groupId,
    required DateTime startsAt,
    required int durationMinutes,
    bool notify = true,
  }) =>
      _api.postJson('/api/teacher/live', data: {
        'title': title,
        'groupe_id': groupId,
        'starts_at': startsAt.toIso8601String(),
        'duration_minutes': durationMinutes,
        'notify': notify,
      });
}
