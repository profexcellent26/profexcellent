import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class PackV2Repository {
  PackV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/packs', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final res = await _client.get('/v2/packs/$id');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/packs', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/packs/$id', data: payload);
  }

  Future<void> delete(String id, {bool hard = false}) async {
    await _client.dio.delete(
      '/v2/packs/$id',
      queryParameters: hard ? {'hard': '1'} : null,
    );
  }

  Future<Map<String, dynamic>> getPackSettingsBase() async {
    final res = await _client.get('/v2/packs/settings/base');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> updatePackSettingsBase(bool publishBase) async {
    await _client.dio.put(
      '/v2/packs/settings/base',
      data: {'publish_base': publishBase},
    );
  }

  Future<Map<String, dynamic>> trashStats() async {
    final res = await _client.get('/v2/packs/trash/stats');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> restorePack(String id) async {
    await _client.post('/v2/packs/$id/restore', data: const {});
  }

  Future<void> assign(String id, int etudiantId) async {
    await _client
        .post('/v2/packs/$id/assigner', data: {'etudiant_id': etudiantId});
  }

  Future<Map<String, dynamic>> myPacks() async {
    final res = await _client.get('/v2/etudiant/mes-packs');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> reserve(String id) async {
    await _client.post('/v2/packs/$id/reserver');
  }
}
