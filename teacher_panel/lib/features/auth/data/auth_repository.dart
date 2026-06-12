import 'package:dio/dio.dart';

import '../../../core/services/storage_service.dart';

/// Centre teacher login (JWT role `prof`).
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  Future<void> saveToken(String token) => StorageService.saveAccessToken(token);

  Future<String?> readToken() => StorageService.getAccessToken();

  Future<void> clearToken() async {
    await StorageService.clearAll();
  }

  Future<String?> readDisplayName() => StorageService.getDisplayName();

  /// Sends a password-reset OTP email (public route, no JWT).
  Future<void> forgotPassword({required String email}) async {
    late final Response<Map<String, dynamic>> res;
    try {
      res = await _dio.post<Map<String, dynamic>>(
        '/api/auth/forgot-password',
        data: {'email': email.trim()},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        throw AuthException(_messageFromBody(data) ?? 'Envoi impossible');
      }
      throw AuthException('Réseau indisponible');
    }
    final data = res.data;
    if (data == null || data['success'] != true) {
      throw AuthException(_messageFromBody(data) ?? 'Envoi impossible');
    }
  }

  /// Returns access token on success; throws [AuthException] if not a teacher account.
  Future<String> login({
    required String email,
    required String password,
  }) async {
    late final Response<Map<String, dynamic>> res;
    try {
      // Backend route: POST /api/v2/auth/login (baseUrl includes host only).
      res = await _dio.post<Map<String, dynamic>>(
        '/api/v2/auth/login',
        data: {'email': email.trim(), 'password': password},
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        throw AuthException(_messageFromBody(data) ?? 'Connexion impossible');
      }
      throw AuthException('Réseau indisponible');
    }
    final data = res.data;
    if (data == null || data['success'] != true) {
      throw AuthException(_messageFromBody(data) ?? 'Connexion impossible');
    }
    final payload = data['data'];
    if (payload is! Map<String, dynamic>) {
      throw AuthException('Réponse invalide');
    }
    final token = payload['access_token'] as String?;
    final user = payload['user'];
    if (token == null || token.isEmpty) {
      throw AuthException('Jeton manquant');
    }
    if (user is Map<String, dynamic>) {
      final role = (user['role'] as String?)?.toLowerCase();
      if (role != 'prof') {
        throw AuthException('Accès réservé aux enseignants');
      }
      final display = _displayNameFromUser(user, email);
      await StorageService.saveDisplayName(display);
    } else {
      await StorageService.saveDisplayName(email.split('@').first);
    }

    await saveToken(token);
    return token;
  }

  /// POST `/api/v2/auth/register` body is **only** `name`, `email`, `password`, `role: prof`.
  /// On success, persists the returned access token (and display name) so an authenticated
  /// follow-up such as [submitTeacherRegistrationRequest] can run.
  Future<void> registerProf({
    required String name,
    required String email,
    required String password,
  }) async {
    late final Response<Map<String, dynamic>> res;
    try {
      res = await _dio.post<Map<String, dynamic>>(
        '/api/v2/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'role': 'prof',
        },
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
        throw AuthException(_messageFromBody(data) ?? 'Inscription impossible');
      }
      throw AuthException('Réseau indisponible');
    }
    final data = res.data;
    if (data == null || data['success'] != true) {
      throw AuthException(_messageFromBody(data) ?? 'Inscription impossible');
    }
    final payload = data['data'];
    if (payload is! Map<String, dynamic>) {
      throw AuthException('Réponse invalide');
    }
    final token = payload['access_token'] as String?;
    final user = payload['user'];
    if (token == null || token.isEmpty) {
      throw AuthException('Jeton manquant');
    }
    if (user is Map<String, dynamic>) {
      final role = (user['role'] as String?)?.toLowerCase();
      if (role != 'prof') {
        await clearToken();
        throw AuthException('Accès réservé aux enseignants');
      }
      final display = _displayNameFromUser(user, email);
      await StorageService.saveDisplayName(display);
    } else {
      await StorageService.saveDisplayName(email.split('@').first);
    }
    await saveToken(token);
  }

  /// Requires a JWT already stored (e.g. immediately after [registerProf]), or pass
  /// [accessToken] so this call still works if the token is cleared from storage right after.
  /// Failures are non-critical: registration already succeeded; errors are ignored.
  Future<void> submitTeacherRegistrationRequest(
    Map<String, dynamic> profilePayload, {
    String? accessToken,
  }) async {
    final token = (accessToken ?? await readToken())?.trim();
    if (token == null || token.isEmpty) {
      return;
    }
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        '/api/teacher/registration-request',
        data: profilePayload,
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
        ),
      );
      final data = res.data;
      if (data != null && data['success'] != true) {
        return;
      }
    } on DioException {
      // Non-critical — continue to login
    } catch (_) {
      // Non-critical — continue to login
    }
  }

  String _displayNameFromUser(Map<String, dynamic> user, String email) {
    final name = (user['name'] as String?)?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }
    final nom = (user['nom'] as String?)?.trim() ?? '';
    final prenom = (user['prenom'] as String?)?.trim() ?? '';
    final combined = '$prenom $nom'.trim();
    if (combined.isNotEmpty) {
      return combined;
    }
    return email.split('@').first;
  }

  String? _messageFromBody(Map<String, dynamic>? body) {
    if (body == null) {
      return null;
    }
    final msg = body['message'];
    if (msg is String) {
      return msg;
    }
    final err = body['error'];
    if (err is String) {
      return err;
    }
    return null;
  }
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
