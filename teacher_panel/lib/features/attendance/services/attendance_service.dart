import '../../../core/services/api_client.dart';

class AttendanceService {
  AttendanceService(this._api);
  final ApiClient _api;

  Future<Map<String, dynamic>> save({
    required int groupId,
    required DateTime date,
    required List<Map<String, dynamic>> marks,
  }) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return _api.postJson('/api/teacher/attendance', data: {
      'groupe_id': groupId,
      'session_date': '$y-$m-$d',
      'marks': marks,
    });
  }

  /// Existing marks for one group + session (GET `/api/teacher/attendance`).
  Future<List<Map<String, dynamic>>> fetchMarks({
    required int groupId,
    required DateTime date,
  }) async {
    final y = date.year.toString().padLeft(4, '0');
    final mo = date.month.toString().padLeft(2, '0');
    final da = date.day.toString().padLeft(2, '0');
    final data = await _api.getJson(
      '/api/teacher/attendance',
      query: {
        'groupe_id': groupId,
        'session_date': '$y-$mo-$da',
      },
    );
    final raw = data['marks'];
    if (raw is! List) {
      return const [];
    }
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
  }
}
