import '../../../core/services/api_client.dart';

class GradesService {
  GradesService(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> listForGroup(int groupId) async {
    final data = await _api.getJson('/api/teacher/grades', query: {'groupe_id': groupId});
    final items = (data['items'] as List<dynamic>?) ?? const [];
    return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
  }

  Future<Map<String, dynamic>> save({
    required int groupId,
    required List<Map<String, dynamic>> entries,
  }) =>
      _api.postJson('/api/teacher/grades', data: {
        'groupe_id': groupId,
        'entries': entries,
      });
}
