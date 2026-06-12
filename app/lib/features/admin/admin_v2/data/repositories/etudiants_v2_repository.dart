import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class EtudiantsV2Repository {
  EtudiantsV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/etudiants', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final res = await _client.get('/v2/etudiants/$id');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/etudiants', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/etudiants/$id', data: payload);
  }

  /// Marks the student as left (same as admin “delete” in UI).
  Future<void> delete(String id,
      {String motifDepart = 'Suppression admin'}) async {
    await _client.dio.delete(
      '/v2/etudiants/$id',
      data: {'motif_depart': motifDepart},
    );
  }

  Future<Map<String, dynamic>> partis({String? search}) async {
    final res = await _client.get('/v2/etudiants/partis', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
    });
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> marquerParti(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/etudiants/$id/marquer-parti', data: payload);
  }

  Future<void> reactiver(String id) async {
    await _client.dio.put('/v2/etudiants/$id/reactiver');
  }

  Future<Map<String, dynamic>> paiements(String id) async {
    final res = await _client.get('/v2/etudiants/$id/paiements');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> presences(String id) async {
    final res = await _client.get('/v2/etudiants/$id/presences');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapports(String id) async {
    final res = await _client.get('/v2/etudiants/$id/rapport');
    return Map<String, dynamic>.from(res.data as Map);
  }

  /// Aliases for clarity in admin UI layers.
  Future<Map<String, dynamic>> etudiantPaiements(String id) => paiements(id);

  Future<Map<String, dynamic>> etudiantPresences(String id) => presences(id);

  Future<Map<String, dynamic>> etudiantRapports(String id) => rapports(id);
}
