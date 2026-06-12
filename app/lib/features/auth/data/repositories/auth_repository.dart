import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:profexcellent/common/integrations/lms_legacy_auth.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/core/tenant/school_tenant_context.dart';
import 'package:profexcellent/features/auth/data/models/auth_response_model.dart';
import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';
import 'package:profexcellent/locator.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;
}

/// Persists session, syncs tenant header via [SchoolTenantContext], caches user in Hive.
class AuthRepository {
  AuthRepository(
    this._userBox, {
    FlutterSecureStorage? secureStorage,
  }) : _secure = secureStorage ?? const FlutterSecureStorage();

  static const hiveBoxName = 'prof_auth';
  static const _userKey = 'prof_user_json';
  static const _refreshKey = 'prof_refresh_token';

  final Box _userBox;
  final FlutterSecureStorage _secure;

  static Future<void> openHiveBox() async {
    if (!Hive.isBoxOpen(hiveBoxName)) {
      await Hive.openBox(hiveBoxName);
    }
  }

  Future<void> _persistSession(AuthResponseModel response) async {
    await AppData.saveAccessToken(response.accessToken);
    try {
      await _secure.write(key: _refreshKey, value: response.refreshToken ?? '');
    } catch (_) {
      // Secure storage may be unavailable on some web contexts; access token is in SharedPreferences.
    }
    final userWithToken = response.user.copyWith(
      token: response.accessToken,
      refreshToken: response.refreshToken,
    );
    try {
      await _userBox.put(_userKey, jsonEncode(userWithToken.toJson()));
    } catch (_) {
      throw AuthException('app.error.generic');
    }
    final sid = response.schoolId ?? userWithToken.schoolId;
    if (sid != null && sid.isNotEmpty) {
      try {
        await locator<SchoolTenantContext>().setSchoolId(sid);
      } catch (_) {}
    }
  }

  Future<AuthResponseModel> login(String email, String password) async {
    final url = '${Constants.profApiBase}v2/auth/login';
    final res = await httpPost(
      url,
      {'email': email.trim(), 'password': password},
      isRedirectingStatusCode: false,
    );
    final response = _parseProfLoginResponse(res);
    await _persistSession(response);
    return response;
  }

  AuthResponseModel _parseProfLoginResponse(dynamic res) {
    Map<String, dynamic> jsonResponse;
    try {
      final decoded = jsonDecode(res.body as String);
      if (decoded is! Map) {
        throw AuthException('app.error.server');
      }
      jsonResponse = Map<String, dynamic>.from(decoded);
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException('app.error.server');
    }

    final statusCode = res.statusCode as int? ?? 0;
    if (statusCode < 200 || statusCode >= 300) {
      throw AuthException(_errorKeyFromResponse(jsonResponse));
    }
    if (!_isApiSuccess(jsonResponse)) {
      throw AuthException(_errorKeyFromResponse(jsonResponse));
    }

    final data = _extractAuthPayload(jsonResponse);
    if (data == null) {
      throw AuthException('app.error.server');
    }

    final accessToken = _readNonEmptyString(data['access_token']) ??
        _readNonEmptyString(data['token']);
    if (accessToken == null) {
      throw AuthException('app.error.generic');
    }

    final refreshToken = _readNonEmptyString(data['refresh_token']);

    final userRaw = data['user'];
    if (userRaw is! Map) {
      throw AuthException('app.error.server');
    }
    final userMap = Map<String, dynamic>.from(userRaw);
    final user = _userFromProfApi(userMap, accessToken, refreshToken);

    final response = AuthResponseModel(
      user: user,
      accessToken: accessToken,
      refreshToken: refreshToken,
      schoolId: user.schoolId,
    );
    return response;
  }

  /// [token] is the provider access token; [email] / [name] required for Google/Facebook.
  Future<AuthResponseModel> socialLogin(
    String provider,
    String token, {
    String? email,
    String? name,
  }) async {
    final e = email ?? '';
    final n = name ?? '';
    bool ok;
    if (provider == 'google') {
      ok = await LmsLegacyAuth.googleLogin(e, token, n);
    } else if (provider == 'facebook') {
      ok = await LmsLegacyAuth.facebookLogin(e, token, n);
    } else {
      throw AuthException('app.error.generic');
    }
    if (!ok) {
      throw AuthException('app.error.generic');
    }
    final access = await AppData.getAccessToken();
    if (access.isEmpty) {
      throw AuthException('app.error.generic');
    }
    final refresh = await _secure.read(key: _refreshKey);
    final user = await LmsLegacyAuth.loadUserFromLmsProfile(
      accessToken: access,
      refreshToken: refresh,
    );
    if (user == null) {
      throw AuthException('app.error.server');
    }
    final response = AuthResponseModel(
      user: user,
      accessToken: access,
      refreshToken: refresh,
      schoolId: user.schoolId,
    );
    await _persistSession(response);
    return response;
  }

  Future<void> logout() async {
    await AppData.clearAccessToken();
    await _secure.delete(key: _refreshKey);
    await _userBox.delete(_userKey);
    await locator<SchoolTenantContext>().setSchoolId(null);
  }

  Future<void> refreshToken() async {
    final stored = await _secure.read(key: _refreshKey);
    if (stored == null || stored.isEmpty) {
      await logout();
      throw AuthException('app.error.generic');
    }
    final url = '${Constants.profApiBase}v2/auth/refresh';
    final res = await httpPost(
      url,
      {'refresh_token': stored},
      isRedirectingStatusCode: false,
    );
    Map<String, dynamic> jsonResponse;
    try {
      jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('app.error.server');
    }
    if (res.statusCode != 200 || jsonResponse['success'] != true) {
      await logout();
      throw AuthException('app.error.generic');
    }
    final data = jsonResponse['data'];
    final newAccess = '${data['access_token'] ?? data['token'] ?? ''}';
    final newRefresh = '${data['refresh_token'] ?? stored}';
    if (newAccess.isEmpty) {
      await logout();
      throw AuthException('app.error.generic');
    }
    await AppData.saveAccessToken(newAccess);
    await _secure.write(key: _refreshKey, value: newRefresh);
    final raw = _userBox.get(_userKey);
    if (raw is String) {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      map['token'] = newAccess;
      map['refresh_token'] = newRefresh;
      await _userBox.put(_userKey, jsonEncode(map));
    }
  }

  Future<void> forgotPassword(String email) async {
    final url = '${Constants.baseUrl}forget-password';
    final res = await httpPost(
      url,
      {
        'type': 'email',
        'email': email.trim(),
      },
      isRedirectingStatusCode: false,
    );
    Map<String, dynamic> jsonResponse;
    try {
      jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('app.error.server');
    }
    if (res.statusCode != 200 || jsonResponse['success'] != true) {
      throw AuthException(_errorKeyFromResponse(jsonResponse));
    }
  }

  /// Maps API [error] / [message] to a localization key when it looks like a key; else generic.
  String _errorKeyFromResponse(Map<String, dynamic> json) {
    final err = json['error'];
    if (err is String && err.isNotEmpty) {
      if (RegExp(r'^[a-z][a-z0-9_.]*$', caseSensitive: false).hasMatch(err) &&
          err.contains('.')) {
        return err;
      }
    }
    return 'app.error.generic';
  }

  bool _isApiSuccess(Map<String, dynamic> json) {
    final success = json['success'];
    if (success is bool) return success;
    if (success is String) {
      return success.toLowerCase() == 'true' || success == '1';
    }
    if (success is num) return success != 0;
    return json.containsKey('data');
  }

  Map<String, dynamic>? _extractAuthPayload(Map<String, dynamic> json) {
    final data = json['data'];
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    if (json.containsKey('access_token') || json.containsKey('token')) {
      return json;
    }
    return null;
  }

  String? _readNonEmptyString(dynamic value) {
    if (value == null) return null;
    final s = value.toString().trim();
    return s.isEmpty ? null : s;
  }

  AuthUserModel _userFromProfApi(
    Map<String, dynamic> userMap,
    String accessToken,
    String? refreshToken,
  ) {
    final role = '${userMap['role'] ?? 'admin'}';
    return AuthUserModel(
      id: '${userMap['id'] ?? ''}',
      name: '${userMap['name'] ?? userMap['email'] ?? ''}',
      email: '${userMap['email'] ?? ''}',
      role: _mapProfApiRole(role),
      schoolId: userMap['school_id']?.toString(),
      token: accessToken,
      refreshToken: refreshToken,
      status: 'active',
    );
  }

  String _mapProfApiRole(String role) {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'admin';
      case 'super_admin':
        return 'super_admin';
      case 'school_admin':
        return 'school_admin';
      case 'prof':
      case 'teacher':
        return 'prof';
      case 'etudiant':
      case 'student':
        return 'etudiant';
      case 'parent':
        return 'parent';
      default:
        return role.toLowerCase();
    }
  }

  Future<void> verifyOtp(String email, String otp) async {
    final url = '${Constants.baseUrl}forget-password/verify';
    final res = await httpPost(
      url,
      {'email': email.trim(), 'code': otp.trim()},
      isRedirectingStatusCode: false,
    );
    Map<String, dynamic> jsonResponse;
    try {
      jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('app.error.server');
    }
    if (res.statusCode != 200 || jsonResponse['success'] != true) {
      throw AuthException(_errorKeyFromResponse(jsonResponse));
    }
  }

  Future<void> resetPasswordWithOtp(
    String email,
    String otp,
    String newPassword,
  ) async {
    final url = '${Constants.baseUrl}forget-password/reset';
    final res = await httpPost(
      url,
      {
        'email': email.trim(),
        'code': otp.trim(),
        'password': newPassword,
        'password_confirmation': newPassword,
      },
      isRedirectingStatusCode: false,
    );
    Map<String, dynamic> jsonResponse;
    try {
      jsonResponse = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException('app.error.server');
    }
    if (res.statusCode != 200 || jsonResponse['success'] != true) {
      throw AuthException(_errorKeyFromResponse(jsonResponse));
    }
  }

  Future<AuthUserModel?> getCurrentUser() async {
    final token = await AppData.getAccessToken();
    if (token.isEmpty) return null;
    final raw = _userBox.get(_userKey);
    if (raw is! String || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return AuthUserModel.fromJson(map).copyWith(token: token);
    } catch (_) {
      return null;
    }
  }
}
