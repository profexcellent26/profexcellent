import 'dart:io';

import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

class StudentHomeworkService {
  StudentHomeworkService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<List<Map<String, dynamic>>> getHomework() async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/homework');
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

  Future<Map<String, dynamic>> getHomeworkDetail(int id) async {
    final Response<dynamic> res =
        await _client.dio.get<dynamic>('/api/student/homework/$id');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('homework_detail_missing');
    }
    return Map<String, dynamic>.from(inner);
  }

  Future<Map<String, dynamic>> submitHomework(
    int id, {
    String? textAnswer,
    File? file,
  }) async {
    final form = FormData();
    if (textAnswer != null && textAnswer.trim().isNotEmpty) {
      form.fields.add(MapEntry('text_answer', textAnswer.trim()));
    }
    if (file != null) {
      final name = _fileBasename(file.path);
      form.files.add(
        MapEntry(
          'file',
          await MultipartFile.fromFile(file.path, filename: name),
        ),
      );
    }

    final Response<dynamic> res = await _client.dio.post<dynamic>(
      '/api/student/homework/$id/submit',
      data: form,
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
      throw StateError('homework_submit_response_missing');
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

String _fileBasename(String path) {
  final n = path.replaceAll(r'\', '/');
  final i = n.lastIndexOf('/');
  return i < 0 ? n : n.substring(i + 1);
}
