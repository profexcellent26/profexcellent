import 'package:dio/dio.dart';

/// Thin convenience wrapper around a shared [Dio] for the API.
class ApiClient {
  ApiClient(this.dio);

  final Dio dio;

  Future<Map<String, dynamic>> getJson(String path, {Map<String, dynamic>? query}) async {
    final res = await dio.get<Map<String, dynamic>>(path, queryParameters: query);
    return _unwrap(res);
  }

  Future<Map<String, dynamic>> postJson(String path, {Object? data}) async {
    final res = await dio.post<Map<String, dynamic>>(path, data: data);
    return _unwrap(res);
  }

  Future<Map<String, dynamic>> putJson(String path, {Object? data}) async {
    final res = await dio.put<Map<String, dynamic>>(path, data: data);
    return _unwrap(res);
  }

  Future<Map<String, dynamic>> deleteJson(String path) async {
    final res = await dio.delete<Map<String, dynamic>>(path);
    return _unwrap(res);
  }

  Map<String, dynamic> _unwrap(Response<Map<String, dynamic>> res) {
    final body = res.data ?? {};
    if (body['success'] == true && body['data'] is Map<String, dynamic>) {
      return body['data'] as Map<String, dynamic>;
    }
    return body;
  }
}
