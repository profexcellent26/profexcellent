import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class PaieEnseignantV2Repository {
  PaieEnseignantV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> rapportMensuel({
    required int mois,
    required int annee,
  }) async {
    final res = await _client.get(
      '/v2/paies-enseignants/rapport/mensuel',
      queryParameters: {'mois': mois, 'annee': annee},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> generer({
    required int enseignantId,
    required int mois,
    required int annee,
  }) async {
    final res = await _client.post(
      '/v2/paies-enseignants/generer',
      data: {
        'enseignant_id': enseignantId,
        'mois': mois,
        'annee': annee,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> genererMasse({
    required int mois,
    required int annee,
  }) async {
    final res = await _client.post(
      '/v2/paies-enseignants/generer-masse',
      data: {'mois': mois, 'annee': annee},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> update(
      int id, Map<String, dynamic> payload) async {
    final res = await _client.dio.put<Map<String, dynamic>>(
      '/v2/paies-enseignants/$id',
      data: payload,
    );
    return Map<String, dynamic>.from(res.data ?? {});
  }
}
