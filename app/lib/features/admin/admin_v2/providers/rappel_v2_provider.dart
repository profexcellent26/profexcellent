import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/rappel_v2_repository.dart';

class RappelV2Provider extends ChangeNotifier {
  RappelV2Provider(this._repo);
  final RappelV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> historique = [];

  Future<Map<String, dynamic>> envoyerPaiements() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _repo.sendPaiements();
      return Map<String, dynamic>.from((res['data'] ?? {}) as Map);
    } catch (_) {
      error = 'app.error.server';
      return {'envoyes': 0, 'erreurs': 1};
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<Map<String, dynamic>> envoyerAbsences() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _repo.sendAbsences();
      return Map<String, dynamic>.from((res['data'] ?? {}) as Map);
    } catch (_) {
      error = 'app.error.server';
      return {'envoyes': 0, 'erreurs': 1};
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> loadHistorique() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _repo.historique();
      final raw = ((res['data'] as Map?)?['items']) as List?;
      historique = raw == null
          ? []
          : raw.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      error = 'app.error.server';
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}
