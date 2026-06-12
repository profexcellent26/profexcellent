import '../../../core/services/api_client.dart';

class GroupsService {
  GroupsService(this._api);
  final ApiClient _api;

  Future<List<dynamic>> list() async {
    final data = await _api.getJson('/api/teacher/groups');
    return (data['items'] as List<dynamic>?) ?? const [];
  }

  Future<List<Map<String, dynamic>>> metaNiveaux() async {
    final data = await _api.getJson('/api/teacher/meta/niveaux');
    final raw = (data['items'] as List<dynamic>?) ?? const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
  }

  Future<List<Map<String, dynamic>>> metaMatieres() async {
    final data = await _api.getJson('/api/teacher/meta/matieres');
    final raw = (data['items'] as List<dynamic>?) ?? const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) =>
      _api.postJson('/api/teacher/groups', data: body);

  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> body) =>
      _api.putJson('/api/teacher/groups/$id', data: body);

  Future<void> destroy(int id) => _api.deleteJson('/api/teacher/groups/$id');

  Future<List<dynamic>> searchStudents(String q) async {
    final data = await _api.getJson('/api/teacher/students/search', query: {'q': q});
    return (data['items'] as List<dynamic>?) ?? const [];
  }

  Future<void> addStudent(int groupId, int studentId) =>
      _api.postJson('/api/teacher/groups/$groupId/students', data: {'student_id': studentId});

  Future<void> removeStudent(int groupId, int studentId) =>
      _api.deleteJson('/api/teacher/groups/$groupId/students/$studentId');
}
