import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/statistiques_v2_repository.dart';

class StatistiquesV2Provider extends ChangeNotifier {
  StatistiquesV2Provider(this._repo);
  final StatistiquesV2Repository _repo;

  bool loading = false;
  String? error;
  Map<String, dynamic>? data;

  /// `daily` | `monthly` | `yearly` — drives chart series from the API.
  String chartRange = 'daily';

  void setChartRange(String range) {
    const allowed = {'daily', 'monthly', 'yearly'};
    if (!allowed.contains(range) || chartRange == range) return;
    chartRange = range;
    notifyListeners();
    loadAdminDashboard();
  }

  Future<void> loadAdminDashboard() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await _repo.adminDashboard(range: chartRange);
      data = (result['data'] as Map?)?.cast<String, dynamic>();
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
