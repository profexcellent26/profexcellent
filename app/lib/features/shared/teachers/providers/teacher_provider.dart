import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_assignment_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_document_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_performance_model.dart';
import 'package:profexcellent/features/shared/teachers/data/models/teacher_profile_model.dart';
import 'package:profexcellent/features/shared/teachers/data/repositories/teacher_repository.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';

enum TeacherUiState { idle, loading, loaded, error, empty }

class TeacherProvider extends ChangeNotifier {
  TeacherProvider(this._repository);

  final TeacherRepository _repository;

  // ── List state ───────────────────────────────────────────────────────────────

  TeacherUiState _state = TeacherUiState.idle;
  TeacherUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  List<TeacherProfileModel> _teachers = [];
  List<TeacherProfileModel> get teachers => List.unmodifiable(_teachers);

  int _page = 1;
  int? _lastPage;
  static const _perPage = 20;
  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  bool get hasMore {
    if (_lastPage != null) return _page < _lastPage!;
    return _teachers.length >= _perPage;
  }

  String? _search;
  String? _subjectFilter;
  String? _statusFilter;

  // ── Detail state ─────────────────────────────────────────────────────────────

  TeacherProfileModel? _detail;
  TeacherProfileModel? get detail => _detail;

  List<TeacherAssignmentModel> _detailAssignments = [];
  List<TeacherAssignmentModel> get detailAssignments =>
      List.unmodifiable(_detailAssignments);

  List<TeacherDocumentModel> _detailDocuments = [];
  List<TeacherDocumentModel> get detailDocuments =>
      List.unmodifiable(_detailDocuments);

  TeacherPerformanceModel? _performance;
  TeacherPerformanceModel? get performance => _performance;

  List<TimetableSlotModel> _schedule = [];
  List<TimetableSlotModel> get schedule => List.unmodifiable(_schedule);

  // ── Assignments (edit screen) ─────────────────────────────────────────────────

  List<TeacherAssignmentModel> _assignments = [];
  List<TeacherAssignmentModel> get assignments =>
      List.unmodifiable(_assignments);

  // ── Load list ────────────────────────────────────────────────────────────────

  Future<void> loadTeachers({
    String? search,
    String? subjectId,
    String? status,
    int page = 1,
    bool append = false,
  }) async {
    _search = search;
    _subjectFilter = subjectId;
    _statusFilter = status;
    _errorKey = null;

    if (!append) {
      _state = TeacherUiState.loading;
      _page = page;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }

    try {
      final nextPage = append ? _page + 1 : 1;
      final r = await _repository.fetchTeachers(
        search: _search,
        subjectId: _subjectFilter,
        status: _statusFilter,
        page: nextPage,
        perPage: _perPage,
      );
      _lastPage = r.lastPage;
      _page = r.currentPage ?? nextPage;
      if (append) {
        _teachers = [..._teachers, ...r.items];
      } else {
        _teachers = r.items;
      }
      _state =
          _teachers.isEmpty ? TeacherUiState.empty : TeacherUiState.loaded;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
      if (!append) _teachers = [];
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
      if (!append) _teachers = [];
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _state == TeacherUiState.loading) return;
    if (!hasMore) return;
    await loadTeachers(
      search: _search,
      subjectId: _subjectFilter,
      status: _statusFilter,
      append: true,
    );
  }

  // ── Load detail ───────────────────────────────────────────────────────────────

  Future<void> loadTeacherById(String id) async {
    _state = TeacherUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final r = await _repository.fetchTeacherById(id);
      _detail = r.teacher;
      _detailAssignments = r.assignments;
      _detailDocuments = r.documents;
      _state = TeacherUiState.loaded;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
      _detail = null;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
      _detail = null;
    }
    notifyListeners();
  }

  // ── Create ────────────────────────────────────────────────────────────────────

  Future<String?> createTeacher(Map<String, dynamic> data) async {
    _state = TeacherUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final id = await _repository.createTeacher(data);
      _state = TeacherUiState.loaded;
      notifyListeners();
      return id;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
    }
    notifyListeners();
    return null;
  }

  // ── Update ────────────────────────────────────────────────────────────────────

  Future<void> updateTeacher(String id, Map<String, dynamic> data) async {
    _state = TeacherUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.updateTeacher(id, data);
      _state = TeacherUiState.loaded;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
    }
    notifyListeners();
  }

  // ── Delete ────────────────────────────────────────────────────────────────────

  Future<void> deleteTeacher(String id) async {
    _state = TeacherUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.deleteTeacher(id);
      _teachers = _teachers.where((t) => t.id != id).toList();
      _state = _teachers.isEmpty ? TeacherUiState.empty : TeacherUiState.loaded;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
    }
    notifyListeners();
  }

  // ── Assignments ───────────────────────────────────────────────────────────────

  Future<void> loadAssignments(String teacherId, {String? academicYear}) async {
    try {
      _assignments = await _repository.fetchAssignments(
        teacherId,
        academicYear: academicYear,
      );
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> saveAssignments(
    String teacherId,
    List<Map<String, String>> assignments,
    String academicYear,
  ) async {
    _state = TeacherUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.saveAssignments(teacherId, assignments, academicYear);
      await loadAssignments(teacherId, academicYear: academicYear);
      _state = TeacherUiState.loaded;
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = TeacherUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = TeacherUiState.error;
    }
    notifyListeners();
  }

  Future<void> removeAssignment(String teacherId, String assignmentId) async {
    try {
      await _repository.removeAssignment(teacherId, assignmentId);
      _assignments =
          _assignments.where((a) => a.id != assignmentId).toList();
      _detailAssignments =
          _detailAssignments.where((a) => a.id != assignmentId).toList();
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Performance ───────────────────────────────────────────────────────────────

  Future<void> loadPerformance(String teacherId, {String? academicYear}) async {
    try {
      _performance = await _repository.fetchPerformance(
        teacherId,
        academicYear: academicYear,
      );
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Documents ─────────────────────────────────────────────────────────────────

  Future<void> uploadDocument(
    String teacherId,
    String filePath,
    String documentType,
  ) async {
    try {
      final doc = await _repository.uploadDocument(
          teacherId, filePath, documentType);
      _detailDocuments = [..._detailDocuments, doc];
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  Future<void> deleteDocument(String teacherId, String docId) async {
    try {
      await _repository.deleteDocument(teacherId, docId);
      _detailDocuments =
          _detailDocuments.where((d) => d.id != docId).toList();
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  // ── Schedule ──────────────────────────────────────────────────────────────────

  Future<void> loadSchedule(String teacherId, {String? academicYear}) async {
    try {
      _schedule = await _repository.fetchSchedule(
        teacherId,
        academicYear: academicYear,
      );
      notifyListeners();
    } on TeacherRepositoryException catch (e) {
      _errorKey = e.messageKey;
      notifyListeners();
    } catch (_) {
      _errorKey = 'app.error.generic';
      notifyListeners();
    }
  }

  void resetListState() {
    _state = TeacherUiState.idle;
    _teachers = [];
    notifyListeners();
  }
}
