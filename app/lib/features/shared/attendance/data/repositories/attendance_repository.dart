import 'dart:convert';
import 'dart:io';

import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/attendance/data/models/attendance_session_model.dart';
import 'package:profexcellent/features/shared/attendance/data/models/attendance_statistics_model.dart';

class AttendanceRepositoryException implements Exception {
  AttendanceRepositoryException(this.messageKey);
  final String messageKey;
}

/// Attendance API — tenant headers applied via [httpGetWithToken] / [httpPostWithToken].
class AttendanceRepository {
  String get _b => Constants.baseUrl;

  Map<String, dynamic> _dataMap(Map<String, dynamic> map) {
    final d = map['data'];
    return d is Map ? Map<String, dynamic>.from(d) : {};
  }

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

  Future<AttendanceSessionModel> openSession({
    required String classId,
    required String dateIso,
    String? subjectId,
    String type = 'daily',
  }) async {
    final res = await httpPostWithToken('${_b}attendance/session/open', {
      'class_id': classId,
      'date': dateIso,
      if (subjectId != null && subjectId.isNotEmpty) 'subject_id': subjectId,
      'type': type,
    });
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dm = _dataMap(map);
    final s = dm['session'] ?? dm;
    if (s is! Map) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    return AttendanceSessionModel.fromJson(Map<String, dynamic>.from(s));
  }

  Future<int> markAttendance({
    required String sessionId,
    required List<Map<String, dynamic>> records,
  }) async {
    final res = await httpPostWithToken('${_b}attendance/mark', {
      'session_id': sessionId,
      'records': records,
    });
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dm = _dataMap(map);
    final n = dm['parents_notified'] ?? 0;
    return int.tryParse('$n') ?? 0;
  }

  Future<void> correctRecord(
    String recordId,
    Map<String, dynamic> body,
  ) async {
    final res = await httpPutWithToken('${_b}attendance/record/$recordId', body);
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
  }

  Future<({
    AttendanceSessionModel? session,
    List<ClassAttendanceStudentRow> students,
  })> fetchClassAttendance(String classId, String dateIso) async {
    final uri = Uri.parse('${_b}attendance/class/$classId').replace(
      queryParameters: {'date': dateIso},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dm = _dataMap(map);
    AttendanceSessionModel? session;
    final rawS = dm['session'];
    if (rawS is Map) {
      session = AttendanceSessionModel.fromJson(Map<String, dynamic>.from(rawS));
    }
    final rawList = dm['students'] ?? dm['rows'];
    final students = <ClassAttendanceStudentRow>[];
    if (rawList is List) {
      for (final e in rawList) {
        if (e is Map) {
          students.add(
            ClassAttendanceStudentRow.fromJson(Map<String, dynamic>.from(e)),
          );
        }
      }
    }
    return (session: session, students: students);
  }

  Future<List<AttendanceCalendarDayModel>> fetchStudentCalendar({
    required String studentId,
    required int month,
    required int year,
  }) async {
    final uri =
        Uri.parse('${_b}attendance/student/$studentId/calendar').replace(
      queryParameters: {
        'month': '$month',
        'year': '$year',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    return _list(map, 'days', AttendanceCalendarDayModel.fromJson);
  }

  Future<StudentAttendanceStatisticsModel> fetchStudentStatistics(
    String studentId,
  ) async {
    final res =
        await httpGetWithToken('${_b}attendance/student/$studentId/statistics');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dm = _dataMap(map);
    return StudentAttendanceStatisticsModel.fromJson(dm);
  }

  Future<List<ClassAttendanceSummaryModel>> fetchClassStatistics({
    String? schoolId,
    String? classId,
  }) async {
    final uri = Uri.parse('${_b}attendance/statistics').replace(
      queryParameters: {
        if (schoolId != null) 'school_id': schoolId,
        if (classId != null) 'class_id': classId,
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    return _list(map, 'classes', ClassAttendanceSummaryModel.fromJson);
  }

  Future<List<AtRiskStudentModel>> fetchAtRiskStudents(String? schoolId) async {
    final uri = Uri.parse('${_b}attendance/at-risk').replace(
      queryParameters: {if (schoolId != null) 'school_id': schoolId},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    return _list(map, 'students', AtRiskStudentModel.fromJson);
  }

  Future<Map<String, dynamic>> fetchReport({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    final uri = Uri.parse('${_b}attendance/report').replace(
      queryParameters: {
        if (schoolId != null) 'school_id': schoolId,
        if (classId != null) 'class_id': classId,
        'month': '$month',
        'year': '$year',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    return _dataMap(map);
  }

  Future<void> openReportPdf({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    final uri = Uri.parse('${_b}attendance/report/pdf').replace(
      queryParameters: {
        if (schoolId != null) 'school_id': schoolId,
        if (classId != null) 'class_id': classId,
        'month': '$month',
        'year': '$year',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    if (res.statusCode != 200) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final ct = res.headers['content-type'] ?? '';
    if (ct.contains('application/json')) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendance_report_$year$month.pdf');
    await file.writeAsBytes(res.bodyBytes);
    await OpenFile.open(file.path);
  }

  Future<void> openReportExcel({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    final uri = Uri.parse('${_b}attendance/report/excel').replace(
      queryParameters: {
        if (schoolId != null) 'school_id': schoolId,
        if (classId != null) 'class_id': classId,
        'month': '$month',
        'year': '$year',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    if (res.statusCode == 501) {
      throw AttendanceRepositoryException('attendance.excel_unavailable');
    }
    if (res.statusCode != 200) {
      throw AttendanceRepositoryException('app.error.generic');
    }
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/attendance_report_$year$month.xlsx');
    await file.writeAsBytes(res.bodyBytes);
    await OpenFile.open(file.path);
  }

  Future<List<AttendanceSessionModel>> fetchTeacherSessions({
    required String teacherId,
    int limit = 20,
  }) async {
    final uri = Uri.parse('${_b}attendance/sessions').replace(
      queryParameters: {
        'teacher_id': teacherId,
        'limit': '$limit',
      },
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      return [];
    }
    return _list(map, 'sessions', AttendanceSessionModel.fromJson);
  }
}
