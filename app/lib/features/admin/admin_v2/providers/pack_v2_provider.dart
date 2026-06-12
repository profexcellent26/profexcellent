import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';

class PackV2Provider extends ChangeNotifier {
  PackV2Provider(this._repo);
  final PackV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];
  Map<String, dynamic>? detailData;

  Future<void> load({Map<String, dynamic>? query}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.list(query: query);
      final raw = data['data'];
      items = raw is Map && raw['packs'] is List
          ? (raw['packs'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadDetail(String id) async {
    loading = true;
    notifyListeners();
    try {
      final data = await _repo.detail(id);
      detailData = Map<String, dynamic>.from((data['data'] ?? {}) as Map);
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadMine() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.myPacks();
      final raw = data['data'];
      items = raw is Map && raw['packs'] is List
          ? (raw['packs'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
