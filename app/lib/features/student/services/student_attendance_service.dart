import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class StudentAttendanceService {
  StudentAttendanceService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<Map<String, dynamic>> getAttendance() async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/attendance');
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
      return {
        'summary': <String, dynamic>{},
        'by_month': <dynamic>[],
      };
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
