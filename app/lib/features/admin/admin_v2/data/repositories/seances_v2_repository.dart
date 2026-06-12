import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class SeancesV2Repository {
  SeancesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/seances', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> planning({Map<String, dynamic>? query}) async {
    final res =
        await _client.get('/v2/seances/planning', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/seances', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/seances/$id', data: payload);
  }

  Future<void> delete(String id) async {
    await _client.dio.delete('/v2/seances/$id');
  }
}
