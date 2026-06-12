import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/services/student_live_service.dart';

/// Live schedule + optional banner when FCM signals `live_started`.
class StudentLiveController extends ChangeNotifier {
  StudentLiveController(this._service);

  final StudentLiveService _service;

  Timer? _poll;

  List<Map<String, dynamic>> liveNow = [];
  List<Map<String, dynamic>> today = [];
  List<Map<String, dynamic>> upcoming = [];
  bool isLoading = false;
  String? error;

  /// When set (e.g. from FCM), list screen shows a persistent join banner.
  int? bannerSessionId;
  String? bannerTitle;

  Future<void> loadSessions() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _service.getLiveSessions();
      liveNow = _listOfMaps(data['live_now']);
      today = _listOfMaps(data['today']);
      upcoming = _listOfMaps(data['upcoming']);
      error = null;
    } catch (e) {
      error = e.toString();
      liveNow = [];
      today = [];
      upcoming = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() => loadSessions();

  void startAutoRefresh() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 30), (_) {
      loadSessions();
    });
  }

  void stopAutoRefresh() {
    _poll?.cancel();
    _poll = null;
  }

  /// Called from FCM when a class goes live.
  void onLiveStartedNotification({required int sessionId, String? title}) {
    if (sessionId > 0) {
      bannerSessionId = sessionId;
      bannerTitle = title;
    }
    notifyListeners();
    loadSessions();
  }

  void clearLiveBanner() {
    bannerSessionId = null;
    bannerTitle = null;
    notifyListeners();
  }

  List<Map<String, dynamic>> _listOfMaps(dynamic raw) {
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  @override
  void dispose() {
    stopAutoRefresh();
    super.dispose();
  }
}
