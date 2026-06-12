import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class StatistiquesV2Repository {
  StatistiquesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> adminDashboard({String? range}) async {
    final res = await _client.get(
      '/v2/stats/admin/dashboard',
      queryParameters: range != null ? {'range': range} : null,
    );
    return Map<String, dynamic>.from(res.data as Map);
  }
}
