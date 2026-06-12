import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/rapports_v2_repository.dart';

class RapportsV2Provider extends ChangeNotifier {
  RapportsV2Provider(this._repo);
  final RapportsV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  Future<void> load(String etudiantId) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.byEtudiant(etudiantId);
      final raw = (data['data'] as Map?)?['rapports'];
      items = raw is List
          ? raw.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
