import '../../core/services/api_client.dart';

class TeacherProfileService {
  TeacherProfileService(this._api);

  final ApiClient _api;

  Future<Map<String, dynamic>> fetch() => _api.getJson('/api/teacher/profile');

  Future<void> save(Map<String, dynamic> body) => _api.putJson('/api/teacher/profile', data: body);

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) =>
      _api.putJson('/api/teacher/password', data: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'new_password_confirm': confirmPassword,
      });
}
