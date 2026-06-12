import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/parent/models/child_model.dart';
import 'package:profexcellent/features/parent/models/parent_dashboard_model.dart';
import 'package:profexcellent/locator.dart';

/// REST client for `/api/parent/*`.
class ParentService {
  ParentService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<ParentDashboardModel> getDashboard() async {
    final res = await _client.dio.get<dynamic>('/api/parent/dashboard');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('parent_dashboard_missing');
    }
    return ParentDashboardModel.fromJson(Map<String, dynamic>.from(inner));
  }

  Future<List<ChildSummary>> getChildren() async {
    final res = await _client.dio.get<dynamic>('/api/parent/children');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) return [];
    final items = inner['items'];
    if (items is! List) return [];
    return items
        .whereType<Map>()
        .map((e) => ChildSummary.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<Map<String, dynamic>> getGrades(int childId) async {
    final res = await _client.dio.get<dynamic>(
      '/api/parent/grades',
      queryParameters: <String, dynamic>{'child_id': childId},
    );
    return _unwrapDataMap(res);
  }

  Future<Map<String, dynamic>> getAttendance(int childId) async {
    final res = await _client.dio.get<dynamic>(
      '/api/parent/attendance',
      queryParameters: <String, dynamic>{'child_id': childId},
    );
    return _unwrapDataMap(res);
  }

  Future<List<Map<String, dynamic>>> getLessons(int childId) async {
    final res = await _client.dio.get<dynamic>(
      '/api/parent/lessons',
      queryParameters: <String, dynamic>{'child_id': childId},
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

  Future<List<Map<String, dynamic>>> getHomework(int childId) async {
    final res = await _client.dio.get<dynamic>(
      '/api/parent/homework',
      queryParameters: <String, dynamic>{'child_id': childId},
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

  Map<String, dynamic> _unwrapDataMap(Response<dynamic> res) {
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('parent_payload_missing');
    }
    return Map<String, dynamic>.from(inner);
  }

  Map<String, dynamic> _unwrap(dynamic body) {
    if (body is String) {
      return <String, dynamic>{'success': false, 'message': body};
    }
    if (body is Map) {
      return Map<String, dynamic>.from(body);
    }
    return <String, dynamic>{};
  }
}
