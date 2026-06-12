import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/services/etudiant_v2_repository.dart';

class EtudiantV2Provider extends ChangeNotifier {
  EtudiantV2Provider(this._repo);
  final EtudiantV2Repository _repo;

  bool loading = false;
  String? error;
  Map<String, dynamic>? profil;
  List<Map<String, dynamic>> seances = [];
  List<Map<String, dynamic>> paiements = [];
  List<Map<String, dynamic>> presences = [];
  List<Map<String, dynamic>> rapports = [];
  List<Map<String, dynamic>> formations = [];
  List<Map<String, dynamic>> notifications = [];

  Future<void> loadAll() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final p = await _repo.profil();
      profil = (p['data'] as Map?)?['profil']?.cast<String, dynamic>();
      final s = await _repo.seances();
      seances = (((s['data'] as Map?)?['items']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      final pay = await _repo.paiements();
      paiements = (((pay['data'] as Map?)?['paiements']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      final pre = await _repo.presences();
      presences = (((pre['data'] as Map?)?['presences']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      final rap = await _repo.rapports();
      rapports = (((rap['data'] as Map?)?['rapports']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      final fo = await _repo.formations();
      formations = (((fo['data'] as Map?)?['formations']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
      final n = await _repo.notifications();
      notifications = (((n['data'] as Map?)?['notifications']) as List?)?.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList() ?? [];
    } catch (_) {
      error = 'app.error.server';
    }
    loading = false;
    notifyListeners();
  }
}
