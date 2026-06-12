import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/seances_v2_repository.dart';

class SeancesV2Provider extends ChangeNotifier {
  SeancesV2Provider(this._repo);
  final SeancesV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  Future<void> load({Map<String, dynamic>? query}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.list(query: query);
      final raw = data['data'];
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
