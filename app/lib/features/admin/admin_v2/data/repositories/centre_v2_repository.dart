import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class CentreV2Repository {
  CentreV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> centre() async {
    final res = await _client.get('/v2/centre');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> parametres() async {
    final res = await _client.get('/v2/centre/parametres');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> updateCentre(Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/centre', data: payload);
  }

  Future<void> updateParametres(Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/centre/parametres', data: payload);
  }
}
