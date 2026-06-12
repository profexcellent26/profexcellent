import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class LiveCourseRepository {
  LiveCourseRepository({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> getLiveCourses({
    String? status,
    int? teacherId,
    int? niveauId,
    int page = 1,
  }) async {
    final q = <String, dynamic>{'page': page};
    if (status != null && status.isNotEmpty) q['status'] = status;
    if (teacherId != null && teacherId > 0) q['teacher_id'] = teacherId;
    if (niveauId != null && niveauId > 0) q['niveau_id'] = niveauId;
    final res = await _client.get('/v2/live-courses', queryParameters: q);
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> getLiveCourseById(String id) async {
    final res = await _client.get('/v2/live-courses/$id');
    final m = Map<String, dynamic>.from(res.data as Map);
    final d = m['data'];
    if (d is Map) {
      return Map<String, dynamic>.from(d);
    }
    return m;
  }

  Future<void> createLiveCourse(
    Map<String, dynamic> data, {
    String? thumbnailPath,
  }) async {
    if (thumbnailPath != null && thumbnailPath.isNotEmpty) {
      final form = FormData.fromMap({
        for (final e in data.entries)
          e.key: e.value == null ? '' : '${e.value}',
        'thumbnail': await MultipartFile.fromFile(thumbnailPath),
      });
      await _client.dio.post('/v2/live-courses', data: form);
    } else {
      await _client.post('/v2/live-courses', data: data);
    }
  }

  Future<void> updateLiveCourse(String id, Map<String, dynamic> data) async {
    await _client.dio.put('/v2/live-courses/$id', data: data);
  }

  Future<void> deleteLiveCourse(String id) async {
    await _client.dio.delete('/v2/live-courses/$id');
  }

  Future<void> enrollInCourse(String id) async {
    await _client.post('/v2/live-courses/$id/enroll');
  }

  Future<void> startCourse(String id) async {
    await _client.post('/v2/live-courses/$id/start');
  }

  Future<void> endCourse(String id) async {
    await _client.post('/v2/live-courses/$id/end');
  }

  Future<Map<String, dynamic>> getEnrolledUsers(String id) async {
    final res = await _client.get('/v2/live-courses/$id/enrolled');
    return Map<String, dynamic>.from(res.data as Map);
  }

  Future<Map<String, dynamic>> getSignedPlayback(String id) async {
    final res = await _client.get('/v2/live-courses/$id/playback-signed');
    final m = Map<String, dynamic>.from(res.data as Map);
    final inner = m['data'];
    if (inner is Map) {
      return Map<String, dynamic>.from(inner);
    }
    return m;
  }
}
