import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/admissions/data/models/academic_year_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_decision_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_form_model.dart';
import 'package:profexcellent/features/shared/admissions/data/models/admission_interview_model.dart';
import 'package:profexcellent/features/shared/admissions/data/repositories/admissions_repository.dart';

enum AdmissionsUiState { idle, loading, loaded, error, empty }

class AdmissionsProvider extends ChangeNotifier {
  AdmissionsProvider(this._repository);

  final AdmissionsRepository _repository;

  AdmissionsUiState _state = AdmissionsUiState.idle;
  AdmissionsUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  // ── Academic years ────────────────────────────────────────────────────────────

  List<AcademicYearModel> _academicYears = [];
  List<AcademicYearModel> get academicYears =>
      List.unmodifiable(_academicYears);

  AcademicYearModel? get currentYear =>
      _academicYears.where((y) => y.isCurrent).firstOrNull ??
      _academicYears.firstOrNull;

  Future<void> loadAcademicYears() async {
    try {
      _academicYears = await _repository.fetchAcademicYears();
      notifyListeners();
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> createAcademicYear(Map<String, dynamic> data) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.createAcademicYear(data);
      await loadAcademicYears();
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<void> updateAcademicYear(
      String id, Map<String, dynamic> data) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.updateAcademicYear(id, data);
      await loadAcademicYears();
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<void> setCurrentYear(String id) async {
    _errorKey = null;
    try {
      await _repository.setCurrentYear(id);
      _academicYears = _academicYears
          .map((y) => AcademicYearModel.fromJson({
                ..._yearJson(y),
                'is_current': y.id == id,
              }))
          .toList();
      notifyListeners();
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Applications list ─────────────────────────────────────────────────────────

  List<AdmissionFormModel> _applications = [];
  List<AdmissionFormModel> get applications =>
      List.unmodifiable(_applications);

  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  int _page = 1;
  int? _lastPage;
  static const _perPage = 20;
  bool get hasMore =>
      _lastPage != null ? _page < _lastPage! : _applications.length >= _perPage;

  String? _filterStatus;
  String? _filterYearId;
  String? _filterSearch;

  Future<void> loadApplications({
    String? status,
    String? academicYearId,
    String? search,
    bool append = false,
  }) async {
    _filterStatus = status;
    _filterYearId = academicYearId;
    _filterSearch = search;
    _errorKey = null;
    if (!append) {
      _state = AdmissionsUiState.loading;
      _page = 1;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }
    try {
      final nextPage = append ? _page + 1 : 1;
      final r = await _repository.fetchApplications(
        status: _filterStatus,
        academicYearId: _filterYearId,
        search: _filterSearch,
        page: nextPage,
        perPage: _perPage,
      );
      _lastPage = r.lastPage;
      _page = r.currentPage ?? nextPage;
      _applications =
          append ? [..._applications, ...r.items] : r.items;
      _state = _applications.isEmpty
          ? AdmissionsUiState.empty
          : AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
      if (!append) _applications = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
      if (!append) _applications = [];
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore ||
        _state == AdmissionsUiState.loading ||
        !hasMore) return;
    await loadApplications(
      status: _filterStatus,
      academicYearId: _filterYearId,
      search: _filterSearch,
      append: true,
    );
  }

  // ── Application detail ────────────────────────────────────────────────────────

  AdmissionDetailResult? _detail;
  AdmissionDetailResult? get detail => _detail;

  Future<void> loadApplicationById(String id) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _detail = await _repository.fetchApplicationById(id);
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
      _detail = null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
      _detail = null;
    }
    notifyListeners();
  }

  Future<void> updateStatus(String id, String status) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.updateStatus(id, status);
      _applications = _applications.map((a) {
        if (a.id == id) {
          return AdmissionFormModel.fromJson({
            ...a.toJson(),
            'id': a.id,
            'school_id': a.schoolId,
            'academic_year_id': a.academicYearId,
            'application_number': a.applicationNumber,
            'status': status,
            'submitted_at': a.submittedAt.toIso8601String(),
          });
        }
        return a;
      }).toList();
      if (_detail != null && _detail!.admission.id == id) {
        _detail = AdmissionDetailResult(
          admission: AdmissionFormModel.fromJson({
            ..._detail!.admission.toJson(),
            'id': id,
            'school_id': _detail!.admission.schoolId,
            'academic_year_id': _detail!.admission.academicYearId,
            'application_number': _detail!.admission.applicationNumber,
            'status': status,
            'submitted_at': _detail!.admission.submittedAt.toIso8601String(),
          }),
          documents: _detail!.documents,
          interviews: _detail!.interviews,
          decision: _detail!.decision,
        );
      }
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<void> scheduleInterview(
      String id, Map<String, dynamic> data) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final interview = await _repository.scheduleInterview(id, data);
      if (_detail != null && _detail!.admission.id == id) {
        _detail = AdmissionDetailResult(
          admission: _detail!.admission,
          documents: _detail!.documents,
          interviews: [..._detail!.interviews, interview],
          decision: _detail!.decision,
        );
      }
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<void> recordInterviewResult(
    String admissionId,
    String interviewId,
    String result,
    String? notes,
  ) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.recordInterviewResult(
          admissionId, interviewId, result, notes);
      if (_detail != null) {
        _detail = AdmissionDetailResult(
          admission: _detail!.admission,
          documents: _detail!.documents,
          interviews: _detail!.interviews.map((i) {
            if (i.id == interviewId) {
              return AdmissionInterviewModel.fromJson({
                'id': i.id,
                'admission_id': i.admissionId,
                'scheduled_date': i.scheduledDate.toIso8601String(),
                'scheduled_time': i.scheduledTime,
                'interviewer_id': i.interviewerId,
                'interviewer_name': i.interviewerName,
                'location': i.location,
                'notes': i.notes,
                'result': result,
                'result_notes': notes,
              });
            }
            return i;
          }).toList(),
          decision: _detail!.decision,
        );
      }
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<void> makeDecision(
      String id, Map<String, dynamic> data) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final decision = await _repository.makeDecision(id, data);
      if (_detail != null) {
        _detail = AdmissionDetailResult(
          admission: _detail!.admission,
          documents: _detail!.documents,
          interviews: _detail!.interviews,
          decision: decision,
        );
      }
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<({String studentId, String? parentUserId})?> enrollStudent(
      String id) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final result = await _repository.enrollStudent(id);
      await updateStatus(id, 'enrolled');
      return result;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
      notifyListeners();
      return null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
      notifyListeners();
      return null;
    }
  }

  Future<List<int>> downloadLetter(String id) {
    return _repository.downloadLetter(id);
  }

  // ── Statistics ────────────────────────────────────────────────────────────────

  AdmissionStats _stats = const AdmissionStats();
  AdmissionStats get stats => _stats;

  Future<void> loadStatistics({String? academicYearId}) async {
    try {
      _stats = await _repository.fetchStatistics(
          academicYearId: academicYearId);
      notifyListeners();
    } catch (_) {
      // Stats failure is non-fatal
      notifyListeners();
    }
  }

  // ── Public form ───────────────────────────────────────────────────────────────

  SchoolPublicInfo? _publicSchoolInfo;
  SchoolPublicInfo? get publicSchoolInfo => _publicSchoolInfo;

  Future<void> loadPublicSchoolInfo(String domain) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _publicSchoolInfo =
          await _repository.fetchPublicSchoolInfo(domain);
      _state = AdmissionsUiState.loaded;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
  }

  Future<String?> submitPublicApplication(
      Map<String, dynamic> data) async {
    _state = AdmissionsUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final appNum =
          await _repository.submitPublicApplication(data);
      _state = AdmissionsUiState.loaded;
      notifyListeners();
      return appNum;
    } on AdmissionsRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = AdmissionsUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = AdmissionsUiState.error;
    }
    notifyListeners();
    return null;
  }

  void resetState() {
    _state = AdmissionsUiState.idle;
    notifyListeners();
  }

  // ── Internal helpers ──────────────────────────────────────────────────────────

  Map<String, dynamic> _yearJson(AcademicYearModel y) => {
        'id': y.id,
        'school_id': y.schoolId,
        'name': y.name,
        'start_date': y.startDate.toIso8601String(),
        'end_date': y.endDate.toIso8601String(),
        'is_current': y.isCurrent,
        'enrollment_open': y.enrollmentOpen,
        'max_capacity': y.maxCapacity,
        'total_applications': y.totalApplications,
      };
}
