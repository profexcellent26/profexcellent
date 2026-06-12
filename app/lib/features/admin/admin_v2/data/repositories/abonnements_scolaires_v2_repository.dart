import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class AbonnementsScolairesV2Repository {
  AbonnementsScolairesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get(
      '/v2/abonnements-scolaires',
      queryParameters: query,
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> trash() async {
    final res = await _client.get('/v2/abonnements-scolaires/trash');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> payload) async {
    final res = await _client.post(
      '/v2/abonnements-scolaires',
      data: payload,
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> update(
      int id, Map<String, dynamic> payload) async {
    final res = await _client.dio.put(
      '/v2/abonnements-scolaires/$id',
      data: payload,
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> delete(int id) async {
    await _client.dio.delete('/v2/abonnements-scolaires/$id');
  }

  Future<void> restore(int id) async {
    await _client.dio.post('/v2/abonnements-scolaires/$id/restore');
  }
}
