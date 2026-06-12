import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/depenses_v2_repository.dart';

class DepensesV2Provider extends ChangeNotifier {
  DepensesV2Provider(this._repo);
  final DepensesV2Repository _repo;

  bool loading = false;
  String? error;
  Map<String, dynamic>? dashboard;

  List<Map<String, dynamic>> get items {
    final d = dashboard;
    if (d == null) return [];
    final raw = d['depenses'];
    if (raw is! List) return [];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  double _toD(dynamic x) {
    if (x == null) return 0;
    if (x is num) return x.toDouble();
    return double.tryParse(x.toString()) ?? 0;
  }

  double get beneficeNet => _toD(dashboard?['benefice_net']);
  double get revenusMois => _toD(dashboard?['revenus_mois']);
  double get totalDepenses => _toD(dashboard?['total_depenses']);

  Map<String, double> get parCategorie {
    final m = dashboard?['par_categorie'];
    if (m is! Map) return {};
    final out = <String, double>{};
    for (final e in m.entries) {
      out['${e.key}'] = _toD(e.value);
    }
    return out;
  }

  List<Map<String, dynamic>> get comparaison6Mois {
    final raw = dashboard?['comparaison_6_mois'];
    if (raw is! List) return [];
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> loadDashboard({required int mois, required int annee}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _repo.dashboard(query: {'mois': mois, 'annee': annee});
      final data = res['data'];
      dashboard = data is Map ? Map<String, dynamic>.from(data) : null;
    } catch (_) {
      error = 'app.error.server';
      dashboard = null;
    }
    loading = false;
    notifyListeners();
  }
}
