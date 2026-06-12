import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/paiements_v2_repository.dart';

class PaiementsV2Provider extends ChangeNotifier {
  PaiementsV2Provider(this._repo);
  final PaiementsV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = <Map<String, dynamic>>[];
  Map<String, dynamic> summary = <String, dynamic>{};

  int mois = DateTime.now().month;
  int annee = DateTime.now().year;
  String statutFilter = '';
  String searchText = '';

  static const int perPage = 10;
  int _page = 1;

  int get currentPage => _page;
  int get lastPage {
    final n = filtered.length;
    if (n == 0) return 1;
    return (n / perPage).ceil();
  }

  int get total => filtered.length;

  List<Map<String, dynamic>> get filtered {
    var list = items;
    final q = searchText.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((e) {
        final t =
            '${e['etudiant_nom']} ${e['numero_etudiant']} ${e['niveau_scolaire']}'
                .toLowerCase();
        return t.contains(q);
      }).toList();
    }
    if (statutFilter.isNotEmpty) {
      list = list
          .where((e) =>
              (e['statut']?.toString().toLowerCase() ?? '') == statutFilter)
          .toList();
    }
    return list;
  }

  List<Map<String, dynamic>> get pageSlice {
    final f = filtered;
    final from = (_page - 1) * perPage;
    return f.skip(from).take(perPage).toList();
  }

  Future<void> loadMensuel() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.rapportMensuel(mois: mois, annee: annee);
      final inner = data['data'];
      if (inner is Map) {
        final sum = inner['summary'];
        summary = sum is Map ? Map<String, dynamic>.from(sum) : {};
        final raw = inner['items'];
        items = raw is List
            ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
            : [];
      } else {
        summary = {};
        items = [];
      }
      _page = 1;
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }

  void setPage(int p) {
    _page = p;
    notifyListeners();
  }

  void setMoisAnnee(int m, int y) {
    mois = m;
    annee = y;
    notifyListeners();
  }

  void setStatut(String s) {
    statutFilter = s;
    _page = 1;
    notifyListeners();
  }

  void setSearch(String q) {
    searchText = q;
    _page = 1;
    notifyListeners();
  }

  /// Liste paginée API (legacy)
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
      summary = {};
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
