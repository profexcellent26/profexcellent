import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/presences_v2_repository.dart';

class PresencesV2Provider extends ChangeNotifier {
  PresencesV2Provider(this._repo);
  final PresencesV2Repository _repo;

  bool loading = false;
  bool success = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  Future<void> loadSeance(String seanceId) async {
    loading = true;
    error = null;
    success = false;
    notifyListeners();
    try {
      final data = await _repo.bySeance(seanceId);
      final raw = (data['data'] as Map?)?['presences'];
      items = raw is List
          ? raw.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> submit(int seanceId, List<Map<String, dynamic>> rows) async {
    loading = true;
    error = null;
    success = false;
    notifyListeners();
    try {
      await _repo.marquer(seanceId, rows);
      success = true;
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
