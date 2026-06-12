import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:profexcellent/common/data/app_data.dart';
import 'package:profexcellent/common/data/app_language.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/core/tenant/tenant_headers.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_assignment_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_document_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_performance_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_profile_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';
import 'package:profexcellent/locator.dart';

class TeacherRepositoryException implements Exception {
  TeacherRepositoryException(this.messageKey);
  final String messageKey;
}

class TeacherRepository {
  String get _base => Constants.baseUrl;

  Future<Map<String, String>> _multipartHeaders() async {
    final token = await AppData.getAccessToken();
    return applySchoolTenantHeaders({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
      'x-api-key': Constants.apiKey,
      'x-locale': locator<AppLanguage>().currentLanguage.toLowerCase(),
    });
  }

  // ── List ────────────────────────────────────────────────────────────────────

  Future<({List<TeacherProfileModel> items, int? lastPage, int? currentPage})>
      fetchTeachers({
    String? search,
    String? subjectId,
    String? status,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (search != null && search.isNotEmpty) 'search': search,
      if (subjectId != null && subjectId.isNotEmpty) 'subject_id': subjectId,
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final uri =
        Uri.parse('${_base}teachers').replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    dynamic raw =
        data is Map ? data['teachers'] ?? data['items'] ?? data['data'] : [];
    if (raw is! List) raw = [];
    final items = raw
        .whereType<Map>()
        .map((e) => TeacherProfileModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = data is Map ? data['meta'] as Map? : null;
    final last =
        meta != null ? int.tryParse('${meta['last_page'] ?? ''}') : null;
    final cur =
        meta != null ? int.tryParse('${meta['current_page'] ?? ''}') : null;
    return (items: items, lastPage: last, currentPage: cur ?? page);
  }

  // ── Detail ───────────────────────────────────────────────────────────────────

  Future<({
    TeacherProfileModel teacher,
    List<TeacherAssignmentModel> assignments,
    List<TeacherDocumentModel> documents,
  })> fetchTeacherById(String id) async {
    final res = await httpGetWithToken('${_base}teachers/$id');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    if (data is! Map) throw TeacherRepositoryException('app.error.server');

    final tMap = data['teacher'] ?? data;
    if (tMap is! Map) throw TeacherRepositoryException('app.error.server');
    final teacher = TeacherProfileModel.fromJson(
        Map<String, dynamic>.from(tMap));

    final assignments = <TeacherAssignmentModel>[];
    if (data['assignments'] is List) {
      for (final e in data['assignments'] as List) {
        if (e is Map) {
          assignments.add(TeacherAssignmentModel.fromJson(
              Map<String, dynamic>.from(e)));
        }
      }
    }
    final documents = <TeacherDocumentModel>[];
    if (data['documents'] is List) {
      for (final e in data['documents'] as List) {
        if (e is Map) {
          documents.add(
              TeacherDocumentModel.fromJson(Map<String, dynamic>.from(e)));
        }
      }
    }
    return (teacher: teacher, assignments: assignments, documents: documents);
  }

  // ── Create ───────────────────────────────────────────────────────────────────

  Future<String?> createTeacher(Map<String, dynamic> body) async {
    final res = await httpPostWithToken('${_base}teachers', body);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    if (data is Map) {
      final t = data['teacher'] ?? data;
      if (t is Map) return t['id']?.toString();
    }
    return null;
  }

  // ── Update ───────────────────────────────────────────────────────────────────

  Future<void> updateTeacher(String id, Map<String, dynamic> body) async {
    final res = await httpPutWithToken('${_base}teachers/$id', body);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
  }

  // ── Delete (soft) ────────────────────────────────────────────────────────────

  Future<void> deleteTeacher(String id) async {
    final res = await httpDeleteWithToken('${_base}teachers/$id', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
  }

  // ── Assignments ───────────────────────────────────────────────────────────────

  Future<List<TeacherAssignmentModel>> fetchAssignments(
    String teacherId, {
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse('${_base}teachers/$teacherId/assignments')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    dynamic list =
        data is Map ? data['assignments'] ?? data['items'] : data;
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) => TeacherAssignmentModel.fromJson(
            Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> saveAssignments(
    String teacherId,
    List<Map<String, String>> assignments,
    String academicYear,
  ) async {
    final body = {
      'academic_year': academicYear,
      'assignments': assignments,
    };
    final res = await httpPostWithToken(
        '${_base}teachers/$teacherId/assignments', body);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
  }

  Future<void> removeAssignment(
      String teacherId, String assignmentId) async {
    final res = await httpDeleteWithToken(
        '${_base}teachers/$teacherId/assignments/$assignmentId', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
  }

  // ── Documents ─────────────────────────────────────────────────────────────────

  Future<TeacherDocumentModel> uploadDocument(
    String teacherId,
    String filePath,
    String documentType,
  ) async {
    final uri = Uri.parse('${_base}teachers/$teacherId/documents');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(await _multipartHeaders());
    request.fields['document_type'] = documentType;
    request.files.add(await http.MultipartFile.fromPath('file', filePath));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if ((res.statusCode != 200 && res.statusCode != 201) ||
        map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    final dMap = data is Map ? data['document'] ?? data : {};
    return TeacherDocumentModel.fromJson(Map<String, dynamic>.from(dMap as Map));
  }

  Future<void> deleteDocument(String teacherId, String docId) async {
    final res = await httpDeleteWithToken(
        '${_base}teachers/$teacherId/documents/$docId', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
  }

  // ── Performance ───────────────────────────────────────────────────────────────

  Future<TeacherPerformanceModel> fetchPerformance(
    String teacherId, {
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse('${_base}teachers/$teacherId/performance')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    if (data is! Map) return const TeacherPerformanceModel();
    return TeacherPerformanceModel.fromJson(Map<String, dynamic>.from(data));
  }

  // ── Schedule (re-uses timetable model) ────────────────────────────────────────

  Future<List<TimetableSlotModel>> fetchSchedule(
    String teacherId, {
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse('${_base}teachers/$teacherId/schedule')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TeacherRepositoryException('app.error.server');
    }
    if (res.statusCode != 200 || map['success'] != true) {
      throw TeacherRepositoryException('app.error.generic');
    }
    final data = map['data'];
    dynamic list = data is Map ? data['slots'] ?? data['items'] : data;
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            TimetableSlotModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
