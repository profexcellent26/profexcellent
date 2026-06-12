import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class StudentGradesService {
  StudentGradesService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> getGrades() async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/grades');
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
      return {'overall_average': null, 'subjects': <dynamic>[]};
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
