import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class PresencesV2Repository {
  PresencesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> bySeance(String seanceId) async {
    final res = await _client.get('/v2/presences/seance/$seanceId');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapport({Map<String, dynamic>? query}) async {
    final res =
        await _client.get('/v2/presences/rapport', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  /// Statistiques et lignes pour un jour et un groupe (vue quotidienne).
  Future<Map<String, dynamic>> jour({
    required String date,
    required int groupeId,
  }) async {
    final res = await _client.get(
      '/v2/presences/jour',
      queryParameters: {'date': date, 'groupe_id': groupeId},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  /// Met à jour les présences existantes (séances du jour) pour un étudiant.
  Future<Map<String, dynamic>> marquerJour({
    required String date,
    required int etudiantId,
    required String statut,
  }) async {
    final res = await _client.post(
      '/v2/presences/jour',
      data: {
        'date': date,
        'etudiant_id': etudiantId,
        'statut': statut,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> marquer(
      int seanceId, List<Map<String, dynamic>> presences) async {
    await _client.post('/v2/presences/marquer', data: {
      'seance_id': seanceId,
      'presences': presences,
    });
  }
}
