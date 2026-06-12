import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class EnseignantsV2Repository {
  EnseignantsV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list({Map<String, dynamic>? query}) async {
    final res = await _client.get('/v2/enseignants', queryParameters: query);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final res = await _client.get('/v2/enseignants/$id');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/enseignants', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/enseignants/$id', data: payload);
  }

  Future<void> delete(String id) async {
    await _client.dio.delete('/v2/enseignants/$id');
  }

  /// Uploads a profile image; returns the public [photo_url] or null on failure.
  Future<String?> uploadProfilePhoto(Uint8List bytes, String filename) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _client.dio.post<Map<String, dynamic>>(
      '/v2/uploads/profile-photo',
      data: formData,
    );
    final map = res.data;
    if (map == null) return null;
    final inner = map['data'];
    if (inner is Map<String, dynamic>) {
      final url = inner['photo_url'];
      if (url is String && url.isNotEmpty) return url;
    }
    return null;
  }

  Future<Map<String, dynamic>> planning(String id, {String? weekStart}) async {
    final res = await _client.get(
      '/v2/enseignants/$id/planning',
      queryParameters: {
        if (weekStart != null && weekStart.isNotEmpty) 'week_start': weekStart,
      },
    );
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> etudiantsByEnseignant(String id) async {
    final res = await _client.get('/v2/enseignants/$id/etudiants');
    return Map<String, dynamic>.from(res.data as Map);
  }
}
