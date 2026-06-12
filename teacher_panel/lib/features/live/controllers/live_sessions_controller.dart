import 'package:flutter/foundation.dart';

import '../services/live_service.dart';

class LiveSessionsController extends ChangeNotifier {
  LiveSessionsController(this._service);

  final LiveService _service;

  bool isLoading = false;
  String? error;
  List<Map<String, dynamic>> sessions = const [];

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final raw = await _service.list();
      sessions = raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
    } catch (e) {
      error = e.toString();
      sessions = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
