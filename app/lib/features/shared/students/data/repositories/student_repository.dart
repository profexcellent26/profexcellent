import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/core/tenant/tenant_headers.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/data/models/parent_info_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_document_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/data/student_local_cache.dart';
import 'package:profexcellent/locator.dart';
import 'package:profexcellent/common/data/app_language.dart';

class StudentRepositoryException implements Exception {
  StudentRepositoryException(this.messageKey);
  final String messageKey;
}

/// Student + classes API — ProfExcellent PHP (`docs/api/02_students_api.md`).
/// Base URL: [Constants.profApiBase]. Successful GETs are cached in Hive.
class StudentRepository {
  StudentRepository(this._cache);

  final StudentLocalCache _cache;

  /// PHP routes live under `/api/students`, `/api/classes`.
  String get _base => Constants.profApiBase;

  Future<Map<String, String>> _multipartHeaders() async {
    final token = await AppData.getAccessToken();
    return applySchoolTenantHeaders({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'x-api-key': Constants.apiKey,
      'x-locale': locator<AppLanguage>().currentLanguage.toLowerCase(),
    });
  }

  StudentRepositoryException _exceptionForResponse(
    int status,
    Map<String, dynamic>? map,
  ) {
    switch (status) {
      case 401:
        return StudentRepositoryException('auth.session_expired');
      case 403:
        return StudentRepositoryException('app.error.permission_denied');
      case 500:
      case 502:
      case 503:
        return StudentRepositoryException('app.error.server_support');
    }
    if (map != null) {
      final err = map['message'] ?? map['error'];
      if (err is String &&
          err.contains('.') &&
          RegExp(r'^[a-z][a-z0-9_.]*$', caseSensitive: false).hasMatch(err)) {
        return StudentRepositoryException(err);
      }
    }
    return StudentRepositoryException('app.error.generic');
  }

  Map<String, dynamic>? _decodeMap(String body) {
    try {
      final o = jsonDecode(body);
      return o is Map<String, dynamic> ? o : null;
    } catch (_) {
      return null;
    }
  }

  List<StudentModel> _parseStudentList(Map<String, dynamic> json) {
    final data = json['data'];
    // Canonical (docs / PHP): { "success": true, "data": [ {...}, ... ], "meta": { ... } }
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => StudentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    // Legacy: { "data": { "students": [...], "meta": {...} } }
    if (data is! Map) return [];
    final raw = data['students'] ?? data['items'] ?? data['data'];
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => StudentModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  ({
    List<StudentModel> items,
    int? lastPage,
    int? currentPage,
    bool fromCache,
  }) _parseListEnvelope(
    Map<String, dynamic> map,
    int fallbackPage, {
    bool fromCache = false,
  }) {
    final items = _parseStudentList(map);
    // Prefer top-level `meta` (canonical); else nested `data.meta` (legacy).
    Map<dynamic, dynamic>? meta;
    if (map['meta'] is Map) {
      meta = map['meta'] as Map<dynamic, dynamic>;
    } else if (map['data'] is Map && (map['data'] as Map)['meta'] is Map) {
      meta = (map['data'] as Map)['meta'] as Map<dynamic, dynamic>;
    }
    final last = meta != null ? int.tryParse('${meta['last_page'] ?? ''}') : null;
    final cur = meta != null
        ? int.tryParse('${meta['current_page'] ?? ''}')
        : null;
    return (
      items: items,
      lastPage: last,
      currentPage: cur ?? fallbackPage,
      fromCache: fromCache,
    );
  }

  Future<http.Response> _getWithNetworkHandling(String url) async {
    try {
      return await httpGetWithToken(url);
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<http.Response> _postWithNetworkHandling(
    String url,
    Object body,
  ) async {
    try {
      return await httpPostWithToken(url, body);
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<http.Response> _putWithNetworkHandling(
    String url,
    Object body,
  ) async {
    try {
      return await httpPutWithToken(url, body);
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<http.Response> _deleteWithNetworkHandling(
    String url,
    Object body,
  ) async {
    try {
      return await httpDeleteWithToken(url, body);
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<
      ({
        List<StudentModel> items,
        int? lastPage,
        int? currentPage,
        bool fromCache,
      })> fetchStudents({
    String? search,
    String? classId,
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.isNotEmpty) 'search': search,
      if (classId != null && classId.isNotEmpty) 'class_id': classId,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri = Uri.parse('${_base}students').replace(queryParameters: qp);

    http.Response res;
    try {
      res = await _getWithNetworkHandling(uri.toString());
    } on StudentRepositoryException catch (e) {
      if (e.messageKey == 'app.error.network') {
        final raw = _cache.readStudentsList(
          page,
          perPage,
          search,
          classId,
          status,
        );
        if (raw != null) {
          final map = _decodeMap(raw);
          if (map != null && map['success'] == true) {
            return _parseListEnvelope(map, page, fromCache: true);
          }
        }
      }
      rethrow;
    }

    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if (res.statusCode == 200 && map['success'] == true) {
      _cache.saveStudentsList(
        page,
        perPage,
        search,
        classId,
        status,
        res.body,
      );
      return _parseListEnvelope(map, page, fromCache: false);
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  Future<
      ({
        StudentModel student,
        ParentInfoModel? parent,
        List<StudentDocumentModel> documents,
        bool fromCache,
      })> fetchStudentById(String id) async {
    final url = '${_base}students/$id';
    http.Response res;
    try {
      res = await _getWithNetworkHandling(url);
    } on StudentRepositoryException catch (e) {
      if (e.messageKey == 'app.error.network') {
        final raw = _cache.readStudentDetail(id);
        if (raw != null) {
          final map = _decodeMap(raw);
          if (map != null && map['success'] == true) {
            final r = _parseStudentDetail(map);
            return (
              student: r.student,
              parent: r.parent,
              documents: r.documents,
              fromCache: true,
            );
          }
        }
      }
      rethrow;
    }

    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if (res.statusCode == 200 && map['success'] == true) {
      _cache.saveStudentDetail(id, res.body);
      final r = _parseStudentDetail(map);
      return (
        student: r.student,
        parent: r.parent,
        documents: r.documents,
        fromCache: false,
      );
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  ({
    StudentModel student,
    ParentInfoModel? parent,
    List<StudentDocumentModel> documents,
  }) _parseStudentDetail(Map<String, dynamic> map) {
    final data = map['data'];
    if (data is! Map) {
      throw StudentRepositoryException('app.error.server');
    }
    final sMap = data['student'] ?? data;
    final student =
        StudentModel.fromJson(Map<String, dynamic>.from(sMap as Map));
    ParentInfoModel? parent;
    if (data['parent'] is Map) {
      parent = ParentInfoModel.fromJson(
        Map<String, dynamic>.from(data['parent'] as Map),
      );
    }
    final docs = <StudentDocumentModel>[];
    if (data['documents'] is List) {
      for (final e in data['documents'] as List) {
        if (e is Map) {
          docs.add(
            StudentDocumentModel.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return (student: student, parent: parent, documents: docs);
  }

  Future<String?> createStudent(Map<String, dynamic> body) async {
    final res = await _postWithNetworkHandling('${_base}students', body);
    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if ((res.statusCode == 200 || res.statusCode == 201) &&
        map['success'] == true) {
      final data = map['data'];
      if (data is Map) {
        final inner = data['student'] ?? data;
        if (inner is Map) {
          return inner['id']?.toString();
        }
      }
      return null;
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  Future<void> uploadStudentDocument(
    String studentId,
    String filePath,
    String documentType,
  ) async {
    final uri = Uri.parse('${_base}students/$studentId/documents');
    final request = http.MultipartRequest('POST', uri);
    try {
      request.headers.addAll(await _multipartHeaders());
      request.fields['document_type'] = documentType;
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      final streamed = await request.send();
      final res = await http.Response.fromStream(streamed);
      final map = _decodeMap(res.body);
      if (map == null) {
        throw StudentRepositoryException('app.error.server');
      }
      if ((res.statusCode != 200 && res.statusCode != 201) ||
          map['success'] != true) {
        throw _exceptionForResponse(res.statusCode, map);
      }
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<void> updateStudent(String id, Map<String, dynamic> body) async {
    final res = await _putWithNetworkHandling('${_base}students/$id', body);
    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if (res.statusCode == 200 && map['success'] == true) {
      return;
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  Future<void> deleteStudent(String id) async {
    final res = await _deleteWithNetworkHandling('${_base}students/$id', {});
    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if (res.statusCode == 200 && map['success'] == true) {
      return;
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  Future<({int ok, int fail, List<String> errors})> importStudents(
    String filePath,
  ) async {
    final uri = Uri.parse('${_base}students/bulk-import');
    final request = http.MultipartRequest('POST', uri);
    try {
      request.headers.addAll(await _multipartHeaders());
      request.files.add(await http.MultipartFile.fromPath('file', filePath));
      final streamed = await request.send();
      final res = await http.Response.fromStream(streamed);
      final map = _decodeMap(res.body);
      if (map == null) {
        throw StudentRepositoryException('app.error.server');
      }
      if (res.statusCode != 200 || map['success'] != true) {
        throw _exceptionForResponse(res.statusCode, map);
      }
      final data = map['data'];
      final ok = data is Map
          ? int.tryParse('${data['imported'] ?? data['success'] ?? 0}') ?? 0
          : 0;
      final fail = data is Map
          ? int.tryParse('${data['failed'] ?? data['errors_count'] ?? 0}') ?? 0
          : 0;
      final errs = <String>[];
      if (data is Map && data['errors'] is List) {
        for (final e in data['errors'] as List) {
          errs.add(e.toString());
        }
      }
      return (ok: ok, fail: fail, errors: errs);
    } on SocketException {
      throw StudentRepositoryException('app.error.network');
    } on http.ClientException {
      throw StudentRepositoryException('app.error.network');
    }
  }

  Future<List<int>> downloadIdCardBytes(String studentId) async {
    final res =
        await _getWithNetworkHandling('${_base}students/$studentId/id-card/pdf');
    if (res.statusCode == 200) {
      final ct = res.headers['content-type'] ?? '';
      if (ct.contains('application/json')) {
        final map = _decodeMap(utf8.decode(res.bodyBytes));
        throw _exceptionForResponse(res.statusCode, map);
      }
      return res.bodyBytes;
    }
    final map = _decodeMap(res.body);
    throw _exceptionForResponse(res.statusCode, map);
  }

  Future<({List<ClassModel> classes, bool fromCache})> fetchClasses({
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse('${_base}classes').replace(queryParameters: qp);

    http.Response res;
    try {
      res = await _getWithNetworkHandling(uri.toString());
    } on StudentRepositoryException catch (e) {
      if (e.messageKey == 'app.error.network') {
        final raw = _cache.readClasses(academicYear);
        if (raw != null) {
          final map = _decodeMap(raw);
          if (map != null && map['success'] == true) {
            return (classes: _parseClasses(map), fromCache: true);
          }
        }
      }
      rethrow;
    }

    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if (res.statusCode == 200 && map['success'] == true) {
      _cache.saveClasses(academicYear, res.body);
      return (classes: _parseClasses(map), fromCache: false);
    }
    throw _exceptionForResponse(res.statusCode, map);
  }

  List<ClassModel> _parseClasses(Map<String, dynamic> map) {
    final data = map['data'];
    final list = data is Map ? data['classes'] ?? data['items'] : data;
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) => ClassModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createClass(Map<String, dynamic> body) async {
    final res = await _postWithNetworkHandling('${_base}classes', body);
    final map = _decodeMap(res.body);
    if (map == null) {
      throw StudentRepositoryException('app.error.server');
    }
    if ((res.statusCode == 200 || res.statusCode == 201) &&
        map['success'] == true) {
      return;
    }
    throw _exceptionForResponse(res.statusCode, map);
  }
}
