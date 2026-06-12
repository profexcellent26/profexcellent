import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';

class EnseignantsV2Provider extends ChangeNotifier {
  EnseignantsV2Provider(this._repo);
  final EnseignantsV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  int currentPage = 1;
  int lastPage = 1;
  int total = 0;
  static const int perPage = 10;

  Future<void> load({Map<String, dynamic>? query}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.list(query: query);
      final raw = data['data'];
      items = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      final meta = data['meta'];
      if (meta is Map) {
        currentPage = (meta['current_page'] as num?)?.toInt() ?? 1;
        lastPage = (meta['last_page'] as num?)?.toInt() ?? 1;
        total = (meta['total'] as num?)?.toInt() ?? items.length;
      } else {
        currentPage = 1;
        lastPage = 1;
        total = items.length;
      }
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
