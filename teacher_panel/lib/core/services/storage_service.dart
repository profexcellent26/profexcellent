import 'package:shared_preferences/shared_preferences.dart';

/// Auth/session persistence via [SharedPreferences] on all platforms (including web).
class StorageService {
  StorageService._();

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String displayNameKey = 'teacher_display_name';
  static const String firstLoginKey = 'first_login';
  static const String firstLoginCiviliteKey = 'first_login_civilite';
  static const String firstLoginPrenomKey = 'first_login_prenom';
  static const String firstLoginNomKey = 'first_login_nom';

  static Future<String?> getAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(accessTokenKey);
  }

  static Future<void> saveAccessToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(accessTokenKey, token);
  }

  static Future<String?> getRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(refreshTokenKey);
  }

  static Future<void> saveRefreshToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(refreshTokenKey, token);
  }

  static Future<String?> getDisplayName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(displayNameKey);
  }

  static Future<void> saveDisplayName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(displayNameKey, name);
  }

  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(accessTokenKey);
    await prefs.remove(refreshTokenKey);
    await prefs.remove(displayNameKey);
    await prefs.remove(firstLoginKey);
    await prefs.remove(firstLoginCiviliteKey);
    await prefs.remove(firstLoginPrenomKey);
    await prefs.remove(firstLoginNomKey);
  }

  /// Set after successful registration; consumed once on [DashboardScreen].
  static Future<void> setPendingRegistrationWelcome({
    required String civilite,
    required String prenom,
    required String nom,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(firstLoginKey, true);
    await prefs.setString(firstLoginCiviliteKey, civilite);
    await prefs.setString(firstLoginPrenomKey, prenom);
    await prefs.setString(firstLoginNomKey, nom);
  }

  /// Reads and clears the first-login welcome payload (shows welcome only once).
  static Future<({bool pending, String? civilite, String? prenom, String? nom})>
      consumeFirstLoginWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(firstLoginKey) != true) {
      return (pending: false, civilite: null, prenom: null, nom: null);
    }
    final civilite = prefs.getString(firstLoginCiviliteKey);
    final prenom = prefs.getString(firstLoginPrenomKey);
    final nom = prefs.getString(firstLoginNomKey);
    await prefs.remove(firstLoginKey);
    await prefs.remove(firstLoginCiviliteKey);
    await prefs.remove(firstLoginPrenomKey);
    await prefs.remove(firstLoginNomKey);
    return (pending: true, civilite: civilite, prenom: prenom, nom: nom);
  }

  static String buildWelcomeMessage({
    required String? civilite,
    required String prenom,
    required String nom,
  }) {
    final p = prenom.trim();
    final n = nom.trim();
    if (civilite == 'Mme') {
      return 'Bienvenue Mme $p $n'.trim();
    }
    return 'Bienvenue M. $p $n'.trim();
  }

  static Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null && token.trim().isNotEmpty;
  }
}
