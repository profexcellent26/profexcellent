import '../../../core/services/api_client.dart';

class LessonsService {
  LessonsService(this._api);
  final ApiClient _api;

  Future<List<dynamic>> list({int? groupId}) async {
    final data = await _api.getJson(
      '/api/teacher/lessons',
      query: groupId != null ? {'group_id': groupId} : null,
    );
    return (data['items'] as List<dynamic>?) ?? const [];
  }

  Future<Map<String, dynamic>> create({
    required String title,
    String description = '',
    int? groupId,
    DateTime? lessonDate,
    String? fileBase64,
    String? fileName,
    bool notify = true,
  }) =>
      _api.postJson('/api/teacher/lessons', data: {
        'title': title,
        'description': description,
        if (groupId != null) 'groupe_id': groupId,
        if (lessonDate != null) 'lesson_date': lessonDate.toIso8601String(),
        if (fileBase64 != null) 'file_base64': fileBase64,
        if (fileName != null) 'file_name': fileName,
        'notify': notify,
      });
}
