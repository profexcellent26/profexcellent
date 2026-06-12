import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class FormationCategoriesV2Repository {
  FormationCategoriesV2Repository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> list() async {
    final res = await _client.get('/v2/formation-categories');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> detail(String id) async {
    final res = await _client.get('/v2/formation-categories/$id');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<void> create(Map<String, dynamic> payload) async {
    await _client.post('/v2/formation-categories', data: payload);
  }

  Future<void> update(String id, Map<String, dynamic> payload) async {
    await _client.dio.put('/v2/formation-categories/$id', data: payload);
  }

  Future<void> destroy(String id) async {
    await _client.dio.delete('/v2/formation-categories/$id');
  }

  Future<void> moveUp(String id) async {
    await _client.post('/v2/formation-categories/$id/move-up');
  }

  Future<void> moveDown(String id) async {
    await _client.post('/v2/formation-categories/$id/move-down');
  }

  /// Uploads a category icon (PNG, JPG, SVG); returns public [icon_url] or null.
  Future<String?> uploadCategoryIcon(Uint8List bytes, String filename) async {
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
    });
    final res = await _client.dio.post<Map<String, dynamic>>(
      '/v2/uploads/category-icon',
      data: formData,
    );
    final map = res.data;
    if (map == null) return null;
    final inner = map['data'];
    if (inner is Map<String, dynamic>) {
      final url = inner['icon_url'];
      if (url is String && url.isNotEmpty) return url;
    }
    return null;
  }
}
