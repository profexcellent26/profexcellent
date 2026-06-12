import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class DepensesV2Repository {
  DepensesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/depenses', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  /// Synthèse liste + stats + graphique (un seul appel).
  Future<Map<String, dynamic>> dashboard({Map<String, dynamic>? query}) async {
    final res =
        await _client.get('/v2/depenses/dashboard', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapport({Map<String, dynamic>? query}) async {
    final res =
        await _client.get('/v2/depenses/rapport', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapportHistorique(
      {Map<String, dynamic>? query}) async {
    final res = await _client.get(
      '/v2/depenses/rapport/historique',
      queryParameters: query,
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/depenses', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/depenses/$id', data: payload);
  }

  Future<void> delete(String id) async {
    await _client.dio.delete('/v2/depenses/$id');
  }
}
