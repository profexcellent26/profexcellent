import 'package:dio/dio.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/features/shared/classroom/data/models/annotation_model.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_file_model.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_model.dart';

class ClassroomRepositoryException implements Exception {
  const ClassroomRepositoryException(this.messageKey);
  final String messageKey;
}

class ClassroomRepository {
  ClassroomRepository(this._client);

  final ProfSchoolApiClient _client;

  // ─── Lessons ────────────────────────────────────────────────────────────────

  Future<List<LessonModel>> fetchLessons({
    String? classId,
    String? subjectId,
    String? search,
    int page = 1,
  }) async {
    try {
      final r = await _client.get<Map<String, dynamic>>(
        '/classroom/lessons',
        queryParameters: {
          if (classId != null) 'class_id': classId,
          if (subjectId != null) 'subject_id': subjectId,
          if (search != null && search.isNotEmpty) 'search': search,
          'page': page,
          'per_page': 20,
        },
      );
      final data = r.data;
      final rows = (data?['data'] as List<dynamic>?) ?? [];
      return rows
          .map((e) => LessonModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.load_failed'));
    }
  }

  Future<LessonModel> fetchLesson(String lessonId) async {
    try {
      final r = await _client.get<Map<String, dynamic>>(
        '/classroom/lessons/$lessonId',
      );
      return LessonModel.fromJson(r.data?['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.load_failed'));
    }
  }

  Future<LessonModel> createLesson(Map<String, dynamic> body) async {
    try {
      final r = await _client.post<Map<String, dynamic>>(
        '/classroom/lessons',
        data: body,
      );
      return LessonModel.fromJson(r.data?['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.save_failed'));
    }
  }

  Future<LessonModel> updateLesson(
      String lessonId, Map<String, dynamic> body) async {
    try {
      final r = await _client.post<Map<String, dynamic>>(
        '/classroom/lessons/$lessonId',
        data: {'_method': 'PUT', ...body},
      );
      return LessonModel.fromJson(r.data?['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.save_failed'));
    }
  }

  // ─── Annotations ────────────────────────────────────────────────────────────

  Future<AnnotationModel?> fetchAnnotation(
      String lessonId, int page) async {
    try {
      final r = await _client.get<Map<String, dynamic>>(
        '/classroom/lessons/$lessonId/annotations',
        queryParameters: {'page': page},
      );
      final data = r.data?['data'];
      if (data == null) return null;
      return AnnotationModel.fromJson(data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.load_failed'));
    }
  }

  Future<void> saveAnnotation(AnnotationModel annotation) async {
    try {
      await _client.post<void>(
        '/classroom/lessons/${annotation.lessonId}/annotations',
        data: annotation.toJson(),
      );
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.save_failed'));
    }
  }

  // ─── Files ──────────────────────────────────────────────────────────────────

  Future<List<LessonFileModel>> fetchFiles(String lessonId) async {
    try {
      final r = await _client.get<Map<String, dynamic>>(
        '/classroom/lessons/$lessonId/files',
      );
      final rows = (r.data?['data'] as List<dynamic>?) ?? [];
      return rows
          .map((e) => LessonFileModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.load_failed'));
    }
  }

  Future<LessonFileModel> uploadFile(
    String lessonId,
    String filePath,
    String fileName, {
    ProgressCallback? onSendProgress,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(filePath, filename: fileName),
        'lesson_id': lessonId,
      });
      final r = await _client.post<Map<String, dynamic>>(
        '/classroom/lessons/$lessonId/files',
        data: formData,
        onSendProgress: onSendProgress,
      );
      return LessonFileModel.fromJson(r.data?['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.upload_failed'));
    }
  }

  Future<void> deleteFile(String fileId) async {
    try {
      await _client.post<void>(
        '/classroom/files/$fileId',
        data: {'_method': 'DELETE'},
      );
    } on DioException catch (e) {
      throw ClassroomRepositoryException(
          _dioKey(e, 'classroom.errors.delete_failed'));
    }
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  String _dioKey(DioException e, String fallback) {
    final msg = (e.response?.data as Map<String, dynamic>?)?['message'];
    return msg?.toString() ?? fallback;
  }
}
