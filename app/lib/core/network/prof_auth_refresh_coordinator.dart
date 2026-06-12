import 'package:flutter/foundation.dart';
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/core/network/jwt_exp.dart';
import 'package:profexcellent/features/auth/data/repositories/auth_repository.dart';
import 'package:profexcellent/locator.dart';

/// Centralizes access-token refresh with **single-flight** semantics so proactive
/// refresh (before requests) and reactive refresh (401) share one in-flight
/// [Future] and avoid duplicate [AuthRepository.refreshToken] calls.
class ProfAuthRefreshCoordinator {
  ProfAuthRefreshCoordinator._();

  static Future<void>? _inFlightRefresh;

  /// Incremented after each successful refresh so callers can detect token rotation.
  static int _tokenGeneration = 0;
  static int get tokenGeneration => _tokenGeneration;

  /// How long before JWT expiry we trigger a proactive refresh.
  static const Duration proactiveThreshold = Duration(seconds: 60);

  /// Reactive 401 path and proactive path both use this.
  static Future<void> singleFlightRefresh() => _runSingleFlightRefresh();

  /// If the access token is a JWT expiring within [proactiveThreshold], refresh first.
  /// Opaque (non-JWT) tokens skip — the server still drives expiry via 401.
  static Future<void> ensureProactiveRefreshIfNeeded() async {
    final token = await AppData.getAccessToken();
    if (token.isEmpty) return;

    final expSec = readJwtExpUnixSeconds(token);
    if (expSec == null) return;

    final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final ttlSec = expSec - nowSec;

    if (ttlSec > proactiveThreshold.inSeconds) return;

    await _runSingleFlightRefresh();
  }

  static Future<void> _runSingleFlightRefresh() async {
    if (_inFlightRefresh != null) {
      await _inFlightRefresh!;
      return;
    }
    final task = _performRefresh();
    _inFlightRefresh = task;
    try {
      await task;
    } finally {
      if (identical(_inFlightRefresh, task)) {
        _inFlightRefresh = null;
      }
    }
  }

  static Future<void> _performRefresh() async {
    if (kDebugMode) {
      debugPrint('[ProfAuth] refresh start (single-flight)');
    }
    try {
      await locator<AuthRepository>().refreshToken();
      _tokenGeneration++;
      if (kDebugMode) {
        debugPrint('[ProfAuth] refresh ok gen=$_tokenGeneration');
      }
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[ProfAuth] refresh failed: $e\n$st');
      }
      rethrow;
    }
  }
}
