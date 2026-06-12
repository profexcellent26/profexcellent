import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/admissions/data/models/academic_year_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_decision_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_document_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_form_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_interview_model.dart';

class AdmissionsRepositoryException implements Exception {
  AdmissionsRepositoryException(this.messageKey);
  final String messageKey;
}

class AdmissionDetailResult {
  AdmissionDetailResult({
    required this.admission,
    required this.documents,
    required this.interviews,
    this.decision,
  });
  final AdmissionFormModel admission;
  final List<AdmissionDocumentModel> documents;
  final List<AdmissionInterviewModel> interviews;
  final AdmissionDecisionModel? decision;
}

class SchoolPublicInfo {
  SchoolPublicInfo({
    required this.name,
    this.logoUrl,
    this.city,
    this.enrollmentOpen = false,
    this.currentYear,
    this.openClasses = const [],
  });
  final String name;
  final String? logoUrl;
  final String? city;
  final bool enrollmentOpen;
  final String? currentYear;
  final List<String> openClasses;
}

class AdmissionsRepository {
  String get _base => Constants.baseUrl;

  // ── Academic years ────────────────────────────────────────────────────────────

  Future<List<AcademicYearModel>> fetchAcademicYears() async {
    final res = await httpGetWithToken('${_base}academic-years');
    final map = _decode(res.body, res.statusCode);
    dynamic list = map['data'] is Map
        ? map['data']['academic_years'] ?? map['data']['items']
        : map['data'];
    if (list is! List) return [];
    return list
        .whereType<Map>()
        .map((e) =>
            AcademicYearModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> createAcademicYear(Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}academic-years', body);
    _decode(res.body, res.statusCode, created: true);
  }

  Future<void> updateAcademicYear(
      String id, Map<String, dynamic> body) async {
    final res =
        await httpPutWithToken('${_base}academic-years/$id', body);
    _decode(res.body, res.statusCode);
  }

  Future<void> setCurrentYear(String id) async {
    final res = await httpPutWithToken(
        '${_base}academic-years/$id/set-current', {});
    _decode(res.body, res.statusCode);
  }

  // ── Public info ───────────────────────────────────────────────────────────────

  Future<SchoolPublicInfo> fetchPublicSchoolInfo(
      String domain) async {
    final res = await httpGetWithToken(
        '${_base}admissions/school/$domain/info');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw AdmissionsRepositoryException('app.error.server');
    }
    final school = map['data']?['school'];
    if (school is! Map) {
      throw AdmissionsRepositoryException('app.error.server');
    }
    final classes = school['open_classes'];
    return SchoolPublicInfo(
      name: '${school['name'] ?? ''}',
      logoUrl: school['logo_url']?.toString(),
      city: school['city']?.toString(),
      enrollmentOpen:
          school['enrollment_open'] == true,
      currentYear: school['current_year']?.toString(),
      openClasses:
          classes is List ? classes.map((e) => '$e').toList() : [],
    );
  }

  // ── Public submission (no auth) ───────────────────────────────────────────────

  Future<String> submitPublicApplication(
      Map<String, dynamic> body) async {
    final res =
        await httpPostWithToken('${_base}admissions/apply', body);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AdmissionsRepositoryException('app.error.generic');
    }
    final data = map['data'];
    return data is Map
        ? '${data['application_number'] ?? ''}'
        : '';
  }

  // ── Authenticated — Applications ──────────────────────────────────────────────

  Future<({List<AdmissionFormModel> items, int? lastPage, int? currentPage})>
      fetchApplications({
    String? status,
    String? academicYearId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final qp = <String, String>{
      'page': '$page',
      'per_page': '$perPage',
      if (status != null && status.isNotEmpty) 'status': status,
      if (academicYearId != null && academicYearId.isNotEmpty)
        'academic_year_id': academicYearId,
      if (search != null && search.isNotEmpty) 'search': search,
    };
    final uri = Uri.parse('${_base}admissions')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    dynamic raw = map['data'] is Map
        ? map['data']['applications'] ?? map['data']['items']
        : [];
    if (raw is! List) raw = [];
    final items = raw
        .whereType<Map>()
        .map((e) =>
            AdmissionFormModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final meta = map['data'] is Map ? map['data']['meta'] as Map? : null;
    return (
      items: items,
      lastPage:
          meta != null ? int.tryParse('${meta['last_page'] ?? ''}') : null,
      currentPage:
          meta != null ? int.tryParse('${meta['current_page'] ?? ''}') : page,
    );
  }

  Future<AdmissionDetailResult> fetchApplicationById(String id) async {
    final res =
        await httpGetWithToken('${_base}admissions/$id');
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    if (data is! Map) throw AdmissionsRepositoryException('app.error.server');
    final admMap = data['admission'] ?? data;
    final admission = AdmissionFormModel.fromJson(
        Map<String, dynamic>.from(admMap as Map));

    final docs = <AdmissionDocumentModel>[];
    if (data['documents'] is List) {
      for (final d in data['documents'] as List) {
        if (d is Map) {
          docs.add(AdmissionDocumentModel.fromJson(
              Map<String, dynamic>.from(d)));
        }
      }
    }

    final interviews = <AdmissionInterviewModel>[];
    if (data['interviews'] is List) {
      for (final i in data['interviews'] as List) {
        if (i is Map) {
          interviews.add(AdmissionInterviewModel.fromJson(
              Map<String, dynamic>.from(i)));
        }
      }
    }

    AdmissionDecisionModel? decision;
    if (data['decision'] is Map) {
      decision = AdmissionDecisionModel.fromJson(
          Map<String, dynamic>.from(data['decision'] as Map));
    }

    return AdmissionDetailResult(
      admission: admission,
      documents: docs,
      interviews: interviews,
      decision: decision,
    );
  }

  Future<void> updateStatus(String id, String status) async {
    final res = await httpPutWithToken(
        '${_base}admissions/$id/status', {'status': status});
    _decode(res.body, res.statusCode);
  }

  Future<AdmissionInterviewModel> scheduleInterview(
      String id, Map<String, dynamic> body) async {
    final res = await httpPostWithToken(
        '${_base}admissions/$id/interview', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final iMap = data is Map ? data['interview'] ?? data : {};
    return AdmissionInterviewModel.fromJson(
        Map<String, dynamic>.from(iMap as Map));
  }

  Future<void> recordInterviewResult(
    String id,
    String interviewId,
    String result,
    String? notes,
  ) async {
    final res = await httpPutWithToken(
      '${_base}admissions/$id/interview/$interviewId',
      {'result': result, if (notes != null) 'result_notes': notes},
    );
    _decode(res.body, res.statusCode);
  }

  Future<AdmissionDecisionModel> makeDecision(
      String id, Map<String, dynamic> body) async {
    final res = await httpPostWithToken(
        '${_base}admissions/$id/decision', body);
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    final dMap = data is Map ? data['decision'] ?? data : {};
    return AdmissionDecisionModel.fromJson(
        Map<String, dynamic>.from(dMap as Map));
  }

  Future<({String studentId, String? parentUserId})> enrollStudent(
      String id) async {
    final res = await httpPostWithToken(
        '${_base}admissions/$id/enroll', {});
    final map = _decode(res.body, res.statusCode, created: true);
    final data = map['data'];
    if (data is! Map) {
      return (studentId: '', parentUserId: null);
    }
    return (
      studentId: '${data['student_id'] ?? ''}',
      parentUserId: data['parent_user_id']?.toString(),
    );
  }

  Future<List<int>> downloadLetter(String id) async {
    final res = await httpGetWithToken(
        '${_base}admissions/$id/letter/pdf');
    if (res.statusCode != 200) {
      throw AdmissionsRepositoryException('app.error.generic');
    }
    return res.bodyBytes;
  }

  Future<AdmissionStats> fetchStatistics(
      {String? academicYearId}) async {
    final qp = <String, String>{
      if (academicYearId != null && academicYearId.isNotEmpty)
        'academic_year_id': academicYearId,
    };
    final uri = Uri.parse('${_base}admissions/statistics')
        .replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = _decode(res.body, res.statusCode);
    final data = map['data'];
    final statsMap = data is Map ? data['stats'] ?? data : {};
    return AdmissionStats.fromJson(
        Map<String, dynamic>.from(statsMap as Map));
  }

  // ── Helper ────────────────────────────────────────────────────────────────────

  Map<String, dynamic> _decode(
    String body,
    int statusCode, {
    bool created = false,
  }) {
    final map = jsonDecode(body);
    if (map is! Map<String, dynamic>) {
      throw AdmissionsRepositoryException('app.error.server');
    }
    final ok = created
        ? (statusCode == 200 || statusCode == 201)
        : statusCode == 200;
    if (!ok || map['success'] != true) {
      throw AdmissionsRepositoryException('app.error.generic');
    }
    return map;
  }
}
