import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Reads runtime configuration with **`--dart-define` first**, then `.env`
/// (flutter_dotenv), then compile-time defaults.
///
/// Safe to call before — or even without — `dotenv.load()`: a missing or
/// uninitialised dotenv simply yields `null` and we fall through.
class Environment {
  Environment._();

  static const String _apiBaseUrlDefault = 'https://api.profexcellent.net';
  static const String _wsBaseUrlDefault = 'wss://api.profexcellent.net:3001';

  static const String _apiBaseUrlDartDefine =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');
  static const String _wsBaseUrlDartDefine =
      String.fromEnvironment('WS_BASE_URL', defaultValue: '');
  static const String _wsUrlDartDefine =
      String.fromEnvironment('WS_URL', defaultValue: '');

  static String? _defineOrNull(String v) {
    final t = v.trim();
    return t.isEmpty ? null : t;
  }

  static String _firstNonEmpty(String? a, String? b, String fallback) {
    if (a != null && a.trim().isNotEmpty) return a.trim();
    if (b != null && b.trim().isNotEmpty) return b.trim();
    return fallback;
  }

  static String get apiBaseUrl => _firstNonEmpty(
        _defineOrNull(_apiBaseUrlDartDefine),
        _dotenv('API_BASE_URL'),
        _apiBaseUrlDefault,
      );

  static String get wsBaseUrl => _firstNonEmpty(
        _defineOrNull(_wsBaseUrlDartDefine),
        _dotenv('WS_BASE_URL'),
        _firstNonEmpty(
          _defineOrNull(_wsUrlDartDefine),
          _dotenv('WS_URL'),
          _wsBaseUrlDefault,
        ),
      );

  static String? _dotenv(String key) {
    if (!dotenv.isInitialized) return null;
    try {
      return dotenv.maybeGet(key);
    } catch (_) {
      return null;
    }
  }
}
