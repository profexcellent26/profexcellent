import 'package:flutter/foundation.dart' show kIsWeb;

/// Compile-time and runtime configuration for ProfExcellent builds.
class AppConfig {
  AppConfig._();

  static const String _apiBaseUrlDefault = 'https://api.profexcellent.net';
  static const String _wsBaseUrlDefault = 'wss://api.profexcellent.net:3001';

  static const String _apiBaseUrlDefine =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String _profApiBaseDefine =
      String.fromEnvironment('PROF_API_BASE', defaultValue: '');
  static const String _wsBaseUrlDefine =
      String.fromEnvironment('WS_BASE_URL', defaultValue: '');

  /// Centre admin V2 home (`/admin/dashboard`). [forceCentreAdminV2] is `true` when
  /// `FORCE_ADMIN` is unset or `true` (`--dart-define=FORCE_ADMIN=true`).
  /// Use `--dart-define=FORCE_ADMIN=false` for legacy super_admin home `/admin/platform/dashboard`.
  static const bool forceCentreAdminV2 =
      bool.fromEnvironment('FORCE_ADMIN', defaultValue: true);

  /// Web admin shortcut: skip LMS and open ProfExcellent GoRouter directly.
  /// Native mobile/tablet builds use splash → login → role home instead.
  static bool get forceAdminEntry => kIsWeb;

  /// API host (no trailing path), e.g. `https://api.profexcellent.net`.
  /// Override: `--dart-define=API_BASE_URL=https://api.profexcellent.net`
  static String get apiBaseUrl {
    final fromDefine = _apiBaseUrlDefine.trim();
    if (fromDefine.isNotEmpty) {
      return fromDefine.replaceAll(RegExp(r'/+$'), '');
    }
    return _apiBaseUrlDefault;
  }

  /// ProfExcellent PHP REST API root (ends with `/api/`).
  /// Override: `--dart-define=PROF_API_BASE=https://api.profexcellent.net/api/`
  static String get profApiBase {
    final fromProf = _profApiBaseDefine.trim();
    if (fromProf.isNotEmpty) {
      return fromProf.endsWith('/') ? fromProf : '$fromProf/';
    }
    return '${apiBaseUrl}/api/';
  }

  /// WebSocket base URL for live features.
  /// Override: `--dart-define=WS_BASE_URL=wss://api.profexcellent.net:3001`
  static String get wsBaseUrl {
    final fromDefine = _wsBaseUrlDefine.trim();
    if (fromDefine.isNotEmpty) {
      return fromDefine;
    }
    return _wsBaseUrlDefault;
  }
}
