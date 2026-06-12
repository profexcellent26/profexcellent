import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class RappelV2Repository {
  RappelV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> sendPaiements() async {
    final res = await _client.post('/v2/rappels/paiements');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> sendAbsences() async {
    final res = await _client.post('/v2/rappels/absences');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> historique() async {
    final res = await _client.get('/v2/rappels/historique');
    return Map<String, dynamic>.from(res.data as Map);
  }
}
