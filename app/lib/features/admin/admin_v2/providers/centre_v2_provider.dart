import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/centre_v2_repository.dart';

class CentreV2Provider extends ChangeNotifier {
  CentreV2Provider(this._repo);
  final CentreV2Repository _repo;

  bool loading = false;
  String? error;
  Map<String, dynamic> centre = {};
  Map<String, dynamic> parametres = {};

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final c = await _repo.centre();
      final p = await _repo.parametres();
      centre = Map<String, dynamic>.from(
          (c['data'] as Map?)?['centre'] as Map? ?? {});
      parametres = Map<String, dynamic>.from(
          (p['data'] as Map?)?['parametres'] as Map? ?? {});
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
