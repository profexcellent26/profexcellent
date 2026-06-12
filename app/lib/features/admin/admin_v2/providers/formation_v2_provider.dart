import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';

class FormationV2Provider extends ChangeNotifier {
  FormationV2Provider(this._repo);
  final FormationV2Repository _repo;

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
      if (raw is Map && raw['formations'] is List) {
        items = (raw['formations'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else {
        items = [];
      }
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
