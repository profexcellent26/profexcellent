import 'dart:io';

import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/locator.dart';

/// REST for `/api/parent/messages/*`.
class ParentMessagesService {
  ParentMessagesService({ProfSchoolApiClient? client})
      : _client = client ?? locator<ProfSchoolApiClient>();

  final ProfSchoolApiClient _client;

  Future<List<Map<String, dynamic>>> getTeachers() async {
    final res =
        await _client.dio.get<dynamic>('/api/parent/messages/teachers');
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

  Future<List<Map<String, dynamic>>> getConversations() async {
    final res =
        await _client.dio.get<dynamic>('/api/parent/messages/conversations');
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is List) {
      return inner
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> getMessages(int conversationId) async {
    final res = await _client.dio.get<dynamic>(
      '/api/parent/messages/$conversationId',
    );
    final env = _unwrap(res.data);
    final inner = env['data'];
    if (inner is! Map) {
      throw StateError('messages_missing');
    }
    return Map<String, dynamic>.from(inner);
  }

  Future<Map<String, dynamic>> sendMessage(
    int conversationId,
    String content, {
    File? file,
  }) async {
    if (file != null) {
      final form = FormData();
      final text = content.trim();
      if (text.isNotEmpty) {
        form.fields.add(MapEntry('content', text));
      }
      final name = file.path.split(RegExp(r'[\\/]')).last;
      form.files.add(
        MapEntry(
          'file',
          await MultipartFile.fromFile(file.path, filename: name),
        ),
      );
      final res = await _client.dio.post<dynamic>(
        '/api/parent/messages/$conversationId',
        data: form,
      );
      final env = _unwrap(res.data);
      _throwIfFailed(res, env);
      final inner = env['data'];
      if (inner is! Map) throw StateError('send_response_missing');
      return Map<String, dynamic>.from(inner);
    }

    final res = await _client.dio.post<dynamic>(
      '/api/parent/messages/$conversationId',
      data: <String, dynamic>{'content': content.trim()},
    );
    final env = _unwrap(res.data);
    _throwIfFailed(res, env);
    final inner = env['data'];
    if (inner is! Map) throw StateError('send_response_missing');
    return Map<String, dynamic>.from(inner);
  }

  Future<Map<String, dynamic>> startConversation(
    int teacherId,
    String firstMessage,
  ) async {
    final res = await _client.dio.post<dynamic>(
      '/api/parent/messages/conversations',
      data: <String, dynamic>{
        'teacher_id': teacherId,
        'first_message': firstMessage.trim(),
      },
    );
    final env = _unwrap(res.data);
    _throwIfFailed(res, env);
    final inner = env['data'];
    if (inner is! Map) throw StateError('start_conv_missing');
    return Map<String, dynamic>.from(inner);
  }

  void _throwIfFailed(Response<dynamic> res, Map<String, dynamic> env) {
    if (env['success'] != true) {
      throw DioException(
        requestOptions: res.requestOptions,
        response: res,
        message: env['message']?.toString(),
      );
    }
  }

  Map<String, dynamic> _unwrap(dynamic body) {
    if (body is Map) return Map<String, dynamic>.from(body);
    return <String, dynamic>{};
  }
}
