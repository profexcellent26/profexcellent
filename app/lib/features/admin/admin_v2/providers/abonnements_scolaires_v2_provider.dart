import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/abonnements_scolaires_v2_repository.dart';

class AbonnementsScolairesV2Provider extends ChangeNotifier {
  AbonnementsScolairesV2Provider(this._repo);
  final AbonnementsScolairesV2Repository _repo;

  bool loading = false;
  String? error;
  List<Map<String, dynamic>> items = [];

  String statutFilter = '';
  String searchText = '';

  Future<void> load({String? statut, String? search}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final q = <String, dynamic>{};
      if (statut != null && statut.isNotEmpty) q['statut'] = statut;
      if (search != null && search.isNotEmpty) q['search'] = search;
      final data = await _repo.list(query: q.isEmpty ? null : q);
      final inner = data['data'];
      final raw = inner is Map ? inner['items'] : null;
      items = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
    } catch (_) {
      error = 'app.error.server';
      items = [];
    }
    loading = false;
    notifyListeners();
  }

  Future<void> refresh() => load(statut: statutFilter, search: searchText);

  void setStatutFilter(String s) {
    statutFilter = s;
    load(statut: s, search: searchText);
  }

  void setSearch(String s) {
    searchText = s;
    load(statut: statutFilter, search: s);
  }
}
