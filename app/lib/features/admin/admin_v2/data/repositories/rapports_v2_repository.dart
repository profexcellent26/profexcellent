import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class RapportsV2Repository {
  RapportsV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> byEtudiant(String id) async {
    final res = await _client.get('/v2/rapports/etudiant/$id');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> createEtudiant(String id, Map<String, dynamic> payload) async {
    await _client.post('/v2/rapports/etudiant/$id', data: payload);
  }

  Future<void> envoyer(String id) async {
    await _client.post('/v2/rapports/$id/envoyer');
  }
}
