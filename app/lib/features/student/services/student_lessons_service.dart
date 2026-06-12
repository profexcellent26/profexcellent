import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/student/models/student_lesson_detail_model.dart';
import 'package:profexcellent/locator.dart';

class StudentLessonsService {
  StudentLessonsService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<List<Map<String, dynamic>>> getLessons({String? groupId}) async {
    final Response<dynamic> res = await _client.dio.get<dynamic>(
      '/api/student/lessons',
      queryParameters: {
        if (groupId != null && groupId.isNotEmpty) 'group_id': groupId,
      },
    );
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) return [];
    final items = inner['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<StudentLessonDetailModel> getLessonDetail(int id) async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/lessons/$id');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('lesson_detail_missing');
    }
    return StudentLessonDetailModel.fromJson(Map<String, dynamic>.from(inner));
  }

  Future<void> markAsRead(int id) async {
    final Response<dynamic> res =
        await _client.dio.post<dynamic>('/api/student/lessons/$id/read');
    final env = _unwrap(res.data);
    if (env['success'] != true) {
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: env['message']?.toString(),
      );
    }
  }

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is! Map) {
      return {'success': false, 'data': null};
    }
    return Map<String, dynamic>.from(raw);
  }
}
