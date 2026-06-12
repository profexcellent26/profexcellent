import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class PaiementsV2Repository {
  PaiementsV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/paiements', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> rapportMensuel({
    required int mois,
    required int annee,
  }) async {
    final res = await _client.get(
      '/v2/paiements/rapport/mensuel',
      queryParameters: {'mois': mois, 'annee': annee},
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/paiements', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/paiements/$id', data: payload);
  }

  Future<List<int>> recuPdf(int id) async {
    final r = await _client.dio.get<List<int>>(
      '/v2/paiements/$id/recu/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return r.data ?? <int>[];
  }
}
