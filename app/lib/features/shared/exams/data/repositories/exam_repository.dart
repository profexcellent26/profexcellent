import 'dart:convert';
import 'dart:io';

import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/exams/data/models/academic_period_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_result_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/grade_scale_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/gradebook_summary_model.dart';

class ExamRepositoryException implements Exception {
  ExamRepositoryException(this.messageKey);
  final String messageKey;
}

class ExamRepository {
  String get _b => Constants.baseUrl;

  List<T> _list<T>(
    Map<String, dynamic> map,
    String key,
    T Function(Map<String, dynamic>) parse,
  ) {
    final data = map['data'];
    dynamic raw = data is Map ? data[key] ?? data['items'] : data;
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => parse(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<ExamModel>> fetchExams({
    String? classId,
    String? subjectId,
    String? periodId,
    String? status,
  }) async {
    final uri = Uri.parse('${_b}exams').replace(
      queryParameters: {
        if (classId != null) 'class_id': classId,
        if (subjectId != null) 'subject_id': subjectId,
        if (periodId != null) 'period_id': periodId,
        if (status != null) 'status': status,
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
    return _list(map, 'exams', ExamModel.fromJson);
  }

  Future<List<ExamModel>> fetchUpcomingExams({
    required String schoolId,
    int days = 7,
  }) async {
    final uri = Uri.parse('${_b}exams/upcoming').replace(
      queryParameters: {'school_id': schoolId, 'days': '$days'},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      return [];
    }
    return _list(map, 'exams', ExamModel.fromJson);
  }

  Future<void> createExam(ExamModel exam) async {
    final res = await httpPostWithToken('${_b}exams', exam.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<void> updateExam(String id, ExamModel exam) async {
    final res = await httpPutWithToken('${_b}exams/$id', exam.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<void> deleteExam(String id) async {
    final res = await httpDeleteWithToken('${_b}exams/$id', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<List<ExamResultModel>> fetchExamResults(String examId) async {
    final res = await httpGetWithToken('${_b}exams/$examId/results');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
    return _list(map, 'results', ExamResultModel.fromJson);
  }

  Future<void> bulkSaveResults(
    String examId,
    List<Map<String, dynamic>> rows,
  ) async {
    final res = await httpPostWithToken(
      '${_b}exams/$examId/results/bulk',
      rows,
    );
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<void> publishResults(String examId) async {
    final res = await httpPostWithToken('${_b}exams/$examId/publish', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<StudentGradebookModel> fetchStudentGradebook(
    String studentId, {
    String? periodId,
    String? academicYear,
  }) async {
    final uri =
        Uri.parse('${_b}gradebook/student/$studentId').replace(
      queryParameters: {
        if (periodId != null) 'period_id': periodId,
        if (academicYear != null) 'academic_year': academicYear,
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
    final d = map['data'];
    if (d is! Map) {
      throw ExamRepositoryException('app.error.generic');
    }
    return StudentGradebookModel.fromJson(Map<String, dynamic>.from(d));
  }

  Future<ClassGradebookOverviewModel> fetchClassGradebook(
    String classId, {
    String? periodId,
  }) async {
    final uri = Uri.parse('${_b}gradebook/class/$classId').replace(
      queryParameters: {if (periodId != null) 'period_id': periodId},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
    final d = map['data'];
    if (d is! Map) {
      throw ExamRepositoryException('app.error.generic');
    }
    return ClassGradebookOverviewModel.fromJson(
      Map<String, dynamic>.from(d),
    );
  }

  Future<void> computeGradebook({
    required String classId,
    required String periodId,
  }) async {
    final uri = Uri.parse('${_b}gradebook/compute').replace(
      queryParameters: {'class_id': classId, 'period_id': periodId},
    );
    final res = await httpPostWithToken(uri.toString(), {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<List<AcademicPeriodModel>> fetchAcademicPeriods() async {
    final res = await httpGetWithToken('${_b}academic-periods');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
    return _list(map, 'periods', AcademicPeriodModel.fromJson);
  }

  Future<void> createAcademicPeriod(AcademicPeriodModel p) async {
    final res = await httpPostWithToken('${_b}academic-periods', p.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw ExamRepositoryException('app.error.generic');
    }
  }

  Future<List<GradeScaleModel>> fetchGradeScales() async {
    final res = await httpGetWithToken('${_b}grade-scales');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      return [];
    }
    return _list(map, 'scales', GradeScaleModel.fromJson);
  }

  Future<void> openClassGradebookPdf({
    required String classId,
    String? periodId,
  }) async {
    final uri = Uri.parse('${_b}gradebook/class/$classId/pdf').replace(
      queryParameters: {if (periodId != null) 'period_id': periodId},
    );
    final res = await httpGetWithToken(uri.toString());
    if (res.statusCode != 200) {
      throw ExamRepositoryException('app.error.generic');
    }
    final ct = res.headers['content-type'] ?? '';
    if (ct.contains('application/json')) {
      throw ExamRepositoryException('app.error.generic');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/gradebook_$classId.pdf');
    await file.writeAsBytes(res.bodyBytes);
    await OpenFile.open(file.path);
  }
}
