import 'package:profexcellent/features/auth/data/models/auth_user_model.dart';
import 'package:profexcellent/legacy/app/models/profile_model.dart';
import 'package:profexcellent/legacy/app/services/authentication_service/authentication_service.dart';
import 'package:profexcellent/legacy/app/services/user_service/user_service.dart';

/// Bridges legacy LMS HTTP auth/profile calls so `features/auth` stays free of
/// `legacy/` imports.
class LmsLegacyAuth {
  static Future<bool> login(String email, String password) async {
    final ok = await AuthenticationService.login(email.trim(), password);
    return ok == true;
  }

  static Future<bool> googleLogin(String email, String token, String name) async {
    final ok = await AuthenticationService.google(email, token, name);
    return ok == true;
  }

  static Future<bool> facebookLogin(
      String email, String token, String name) async {
    final ok = await AuthenticationService.facebook(email, token, name);
    return ok == true;
  }

  static Future<AuthUserModel?> loadUserFromLmsProfile({
    required String accessToken,
    required String? refreshToken,
  }) async {
    final profile = await UserService.getProfile();
    if (profile == null) return null;
    return _fromProfile(profile, accessToken, refreshToken);
  }

  static String _mapProfileRole(ProfileModel p) {
    final r = (p.roleName ?? 'user').toLowerCase();
    if (r == 'organization') return 'school_admin';
    if (r.contains('teacher') || r == 'instructor') return 'teacher';
    if (r == 'admin') return 'super_admin';
    if (r == 'parent') return 'parent';
    return 'student';
  }

  static AuthUserModel _fromProfile(
    ProfileModel p,
    String accessToken,
    String? refreshToken,
  ) {
    final role = _mapProfileRole(p);
    final schoolId = p.organId?.toString();
    return AuthUserModel(
      id: '${p.id ?? ''}',
      name: p.fullName ?? '',
      email: p.email ?? '',
      role: role,
      schoolId: schoolId,
      avatar: p.avatar,
      token: accessToken,
      refreshToken: refreshToken,
      status: p.status ?? 'active',
    );
  }
}
