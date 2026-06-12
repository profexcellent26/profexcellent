import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/attendance/data/attendance_local_store.dart';
import 'package:profexcellent/features/shared/attendance/data/models/attendance_session_model.dart';
import 'package:profexcellent/features/shared/attendance/data/models/attendance_statistics_model.dart';
import 'package:profexcellent/features/shared/attendance/data/repositories/attendance_repository.dart';

enum AttendanceUiState { idle, loading, loaded, error, empty }

class AttendanceProvider extends ChangeNotifier {
  AttendanceProvider(this._repository, [AttendanceLocalStore? local])
      : _local = local ?? AttendanceLocalStore();

  final AttendanceRepository _repository;
  final AttendanceLocalStore _local;

  AttendanceUiState _state = AttendanceUiState.idle;
  AttendanceUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  AttendanceSessionModel? _activeSession;
  AttendanceSessionModel? get activeSession => _activeSession;

  List<ClassAttendanceStudentRow> _classRows = [];
  List<ClassAttendanceStudentRow> get classRows => List.unmodifiable(_classRows);

  List<AttendanceCalendarDayModel> _calendarDays = [];
  List<AttendanceCalendarDayModel> get calendarDays =>
      List.unmodifiable(_calendarDays);

  StudentAttendanceStatisticsModel? _studentStats;
  StudentAttendanceStatisticsModel? get studentStats => _studentStats;

  List<ClassAttendanceSummaryModel> _classSummaries = [];
  List<ClassAttendanceSummaryModel> get classSummaries =>
      List.unmodifiable(_classSummaries);

  List<AtRiskStudentModel> _atRisk = [];
  List<AtRiskStudentModel> get atRisk => List.unmodifiable(_atRisk);

  Map<String, dynamic> _report = {};
  Map<String, dynamic> get report => Map.unmodifiable(_report);

  List<AttendanceSessionModel> _teacherHistory = [];
  List<AttendanceSessionModel> get teacherHistory =>
      List.unmodifiable(_teacherHistory);

  void _setError(String key) {
    _errorKey = key;
    _state = AttendanceUiState.error;
    notifyListeners();
  }

  Future<void> openSession(
    String classId,
    String dateIso, {
    String? subjectId,
  }) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _activeSession = await _repository.openSession(
        classId: classId,
        dateIso: dateIso,
        subjectId: subjectId,
      );
      _state = AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _activeSession = null;
      _setError(e.messageKey);
    } catch (_) {
      _activeSession = null;
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<int> markAttendance(
    String sessionId,
    List<Map<String, dynamic>> records,
  ) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final n = await _repository.markAttendance(
        sessionId: sessionId,
        records: records,
      );
      await _local.rememberParentsNotified(sessionId, n);
      _state = AttendanceUiState.loaded;
      notifyListeners();
      return n;
    } on AttendanceRepositoryException catch (e) {
      _setError(e.messageKey);
      notifyListeners();
      return 0;
    } catch (_) {
      _setError('app.error.generic');
      notifyListeners();
      return 0;
    }
  }

  Future<void> correctRecord(String recordId, Map<String, dynamic> body) async {
    try {
      await _repository.correctRecord(recordId, body);
    } on AttendanceRepositoryException catch (e) {
      _setError(e.messageKey);
    } catch (_) {
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadClassAttendance(String classId, String dateIso) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final r = await _repository.fetchClassAttendance(classId, dateIso);
      _activeSession = r.session;
      _classRows = r.students;
      _state = _classRows.isEmpty && _activeSession == null
          ? AttendanceUiState.empty
          : AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _classRows = [];
      _setError(e.messageKey);
    } catch (_) {
      _classRows = [];
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadStudentCalendar(
    String studentId,
    int month,
    int year,
  ) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _calendarDays = await _repository.fetchStudentCalendar(
        studentId: studentId,
        month: month,
        year: year,
      );
      _state =
          _calendarDays.isEmpty ? AttendanceUiState.empty : AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _calendarDays = [];
      _setError(e.messageKey);
    } catch (_) {
      _calendarDays = [];
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadStudentStatistics(String studentId) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _studentStats = await _repository.fetchStudentStatistics(studentId);
      _state = AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _studentStats = null;
      _setError(e.messageKey);
    } catch (_) {
      _studentStats = null;
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadClassStatistics({
    String? schoolId,
    String? classId,
  }) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _classSummaries = await _repository.fetchClassStatistics(
        schoolId: schoolId,
        classId: classId,
      );
      _state = _classSummaries.isEmpty
          ? AttendanceUiState.empty
          : AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _classSummaries = [];
      _setError(e.messageKey);
    } catch (_) {
      _classSummaries = [];
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadAtRiskStudents(String? schoolId) async {
    try {
      _atRisk = await _repository.fetchAtRiskStudents(schoolId);
    } on AttendanceRepositoryException catch (e) {
      _atRisk = [];
      _errorKey = e.messageKey;
    } catch (_) {
      _atRisk = [];
      _errorKey = 'app.error.generic';
    }
    notifyListeners();
  }

  Future<void> loadReport({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _report = await _repository.fetchReport(
        schoolId: schoolId,
        classId: classId,
        month: month,
        year: year,
      );
      _state = AttendanceUiState.loaded;
    } on AttendanceRepositoryException catch (e) {
      _report = {};
      _setError(e.messageKey);
    } catch (_) {
      _report = {};
      _setError('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> exportReportPdf({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    try {
      await _repository.openReportPdf(
        schoolId: schoolId,
        classId: classId,
        month: month,
        year: year,
      );
    } on AttendanceRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> exportReportExcel({
    String? schoolId,
    String? classId,
    required int month,
    required int year,
  }) async {
    try {
      await _repository.openReportExcel(
        schoolId: schoolId,
        classId: classId,
        month: month,
        year: year,
      );
    } on AttendanceRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> loadTeacherHistory(String teacherId) async {
    _state = AttendanceUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _teacherHistory =
          await _repository.fetchTeacherSessions(teacherId: teacherId);
      _state = _teacherHistory.isEmpty
          ? AttendanceUiState.empty
          : AttendanceUiState.loaded;
    } catch (_) {
      _teacherHistory = [];
      _state = AttendanceUiState.empty;
    }
    notifyListeners();
  }

  Future<void> cacheDayStatuses({
    required String isoDate,
    required List<MapEntry<String, String>> studentIdToStatus,
  }) async {
    for (final e in studentIdToStatus) {
      await _local.cacheStudentDayStatus(
        studentId: e.key,
        isoDate: isoDate,
        status: e.value,
      );
    }
  }

  Future<String?> cachedTodayStatus(String studentId, String isoDate) {
    return _local.readTodayStatus(studentId, isoDate);
  }

  Future<int?> notifiedCountForSession(String sessionId) {
    return _local.parentsNotifiedFor(sessionId);
  }
}
