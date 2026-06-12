import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

/// Teacher-panel live sessions (`teacher_live_sessions`) for centre élève.
class StudentLiveService {
  StudentLiveService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> getLiveSessions() async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/live');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      return {'live_now': [], 'today': [], 'upcoming': []};
    }
    return Map<String, dynamic>.from(inner);
  }

  Future<Map<String, dynamic>> joinSession(int sessionId) async {
    final Response<dynamic> res = await _client.dio.post<dynamic>(
      '/api/student/live/join',
      data: {'session_id': sessionId},
    );
    final env = _unwrap(res.data);
    if (env['success'] != true) {
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: env['message']?.toString(),
      );
    }
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('join_live_missing_data');
    }
    return Map<String, dynamic>.from(inner);
  }

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is! Map) {
      return {'success': false, 'data': null};
    }
    return Map<String, dynamic>.from(raw);
  }
}
