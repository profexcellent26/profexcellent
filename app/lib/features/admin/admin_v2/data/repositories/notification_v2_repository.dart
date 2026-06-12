import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class NotificationV2Repository {
  NotificationV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list() async {
    final res = await _client.get('/v2/notifications');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> send(Map<String, dynamic> payload) async {
    await _client.post('/v2/notifications/envoyer', data: payload);
  }
}
