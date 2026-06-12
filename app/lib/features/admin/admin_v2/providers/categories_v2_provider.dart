import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_categories_v2_repository.dart';

class CategoriesV2Provider extends ChangeNotifier {
  CategoriesV2Provider(this._repo);
  final FormationCategoriesV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.list();
      final raw = data['data'];
      if (raw is Map && raw['categories'] is List) {
        items = (raw['categories'] as List)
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

  Future<void> moveUp(String id) async {
    await _repo.moveUp(id);
    await load();
  }

  Future<void> moveDown(String id) async {
    await _repo.moveDown(id);
    await load();
  }

  Future<void> destroy(String id) async {
    await _repo.destroy(id);
    await load();
  }
}
