import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class EtudiantV2Repository {
  EtudiantV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();
  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> profil() async {
    final res = await _client.get('/v2/etudiant/mon-profil');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> seances() async {
    final res = await _client.get('/v2/etudiant/mes-seances');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> paiements() async {
    final res = await _client.get('/v2/etudiant/mes-paiements');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> presences() async {
    final res = await _client.get('/v2/etudiant/mes-presences');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapports() async {
    final res = await _client.get('/v2/etudiant/mes-rapports');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> formations() async {
    final res = await _client.get('/v2/etudiant/mes-formations');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> notifications() async {
    final res = await _client.get('/v2/etudiant/notifications');
    return Map<String, dynamic>.from(res.data as Map);
  }
}
