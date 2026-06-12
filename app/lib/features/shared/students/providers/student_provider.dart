import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/students/data/models/class_model.dart';
import 'package:profexcellent/features/shared/students/data/models/parent_info_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_document_model.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';
import 'package:profexcellent/features/shared/students/data/repositories/student_repository.dart';

enum StudentUiState { idle, loading, loaded, error, empty }

class StudentProvider extends ChangeNotifier {
  StudentProvider(this._repository);

  final StudentRepository _repository;

  StudentUiState _state = StudentUiState.idle;
  StudentUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  /// True when list/detail/classes were served from Hive after a network failure.
  bool _fromOfflineCache = false;
  bool get fromOfflineCache => _fromOfflineCache;

  List<StudentModel> _students = [];
  List<StudentModel> get students => List.unmodifiable(_students);

  int _page = 1;
  int? _lastPage;
  static const _perPage = 20;
  bool _loadingMore = false;
  bool get loadingMore => _loadingMore;
  bool get hasMore {
    if (_lastPage != null) return _page < _lastPage!;
    return _students.length >= _perPage;
  }

  String? _search;
  String? _classId;
  String? _statusFilter;

  StudentModel? _detail;
  ParentInfoModel? _detailParent;
  List<StudentDocumentModel> _detailDocs = [];
  StudentModel? get detail => _detail;
  ParentInfoModel? get detailParent => _detailParent;
  List<StudentDocumentModel> get detailDocuments => List.unmodifiable(_detailDocs);

  List<ClassModel> _classes = [];
  List<ClassModel> get classes => List.unmodifiable(_classes);

  bool _classesLoading = false;
  bool get classesLoading => _classesLoading;

  String? _classesErrorKey;
  String? get classesErrorKey => _classesErrorKey;

  Future<void> loadStudents({
    String? search,
    String? classId,
    String? status,
    int page = 1,
    bool append = false,
  }) async {
    _search = search;
    _classId = classId;
    _statusFilter = status;
    _errorKey = null;
    if (!append) {
      _state = StudentUiState.loading;
      _fromOfflineCache = false;
      _page = page;
      notifyListeners();
    } else {
      _loadingMore = true;
      notifyListeners();
    }
    try {
      final nextPage = append ? _page + 1 : 1;
      final r = await _repository.fetchStudents(
        search: _search,
        classId: _classId,
        status: _statusFilter,
        page: nextPage,
        perPage: _perPage,
      );
      _lastPage = r.lastPage;
      _page = r.currentPage ?? nextPage;
      if (r.fromCache) {
        _fromOfflineCache = true;
      } else if (!append) {
        _fromOfflineCache = false;
      }
      if (append) {
        _students = [..._students, ...r.items];
      } else {
        _students = r.items;
      }
      _state = _students.isEmpty ? StudentUiState.empty : StudentUiState.loaded;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      if (!append) {
        _state = StudentUiState.error;
        _students = [];
        _fromOfflineCache = false;
      } else {
        // Keep showing the first page; pagination failure is non-fatal.
        _state =
            _students.isEmpty ? StudentUiState.error : StudentUiState.loaded;
      }
    } catch (_) {
      _errorKey = 'app.error.generic';
      if (!append) {
        _state = StudentUiState.error;
        _students = [];
        _fromOfflineCache = false;
      } else {
        _state =
            _students.isEmpty ? StudentUiState.error : StudentUiState.loaded;
      }
    }
    _loadingMore = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || _state == StudentUiState.loading) return;
    if (!hasMore) return;
    await loadStudents(
      search: _search,
      classId: _classId,
      status: _statusFilter,
      append: true,
    );
  }

  Future<void> loadStudentById(String id) async {
    _state = StudentUiState.loading;
    _errorKey = null;
    _fromOfflineCache = false;
    notifyListeners();
    try {
      final r = await _repository.fetchStudentById(id);
      _detail = r.student;
      _detailParent = r.parent;
      _detailDocs = r.documents;
      _fromOfflineCache = r.fromCache;
      _state = StudentUiState.loaded;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = StudentUiState.error;
      _detail = null;
      _fromOfflineCache = false;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = StudentUiState.error;
      _detail = null;
      _fromOfflineCache = false;
    }
    notifyListeners();
  }

  Future<String?> createStudent(Map<String, dynamic> data) async {
    _state = StudentUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final id = await _repository.createStudent(data);
      _state = StudentUiState.loaded;
      notifyListeners();
      return id;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = StudentUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = StudentUiState.error;
    }
    notifyListeners();
    return null;
  }

  Future<void> uploadDocument(
    String studentId,
    String filePath,
    String documentType,
  ) async {
    await _repository.uploadStudentDocument(studentId, filePath, documentType);
  }

  Future<void> updateStudent(String id, Map<String, dynamic> data) async {
    _state = StudentUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.updateStudent(id, data);
      _state = StudentUiState.loaded;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = StudentUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = StudentUiState.error;
    }
    notifyListeners();
  }

  Future<void> deleteStudent(String id) async {
    _state = StudentUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      await _repository.deleteStudent(id);
      _students = _students.where((e) => e.id != id).toList();
      _state = _students.isEmpty ? StudentUiState.empty : StudentUiState.loaded;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = StudentUiState.error;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = StudentUiState.error;
    }
    notifyListeners();
  }

  Future<({int ok, int fail, List<String> errors})> importStudents(
    String path,
  ) async {
    _state = StudentUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      final r = await _repository.importStudents(path);
      _state = StudentUiState.loaded;
      notifyListeners();
      return r;
    } on StudentRepositoryException catch (e) {
      _errorKey = e.messageKey;
      _state = StudentUiState.error;
      notifyListeners();
      rethrow;
    } catch (_) {
      _errorKey = 'app.error.generic';
      _state = StudentUiState.error;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> loadClasses({String? academicYear}) async {
    _classesLoading = true;
    _classesErrorKey = null;
    notifyListeners();
    try {
      final r = await _repository.fetchClasses(academicYear: academicYear);
      _classes = r.classes;
      if (r.fromCache) {
        _fromOfflineCache = true;
      }
    } on StudentRepositoryException catch (e) {
      _classesErrorKey = e.messageKey;
    } catch (_) {
      _classesErrorKey = 'app.error.generic';
    }
    _classesLoading = false;
    notifyListeners();
  }

  Future<List<int>> downloadIdCard(String studentId) {
    return _repository.downloadIdCardBytes(studentId);
  }

  void resetListState() {
    _state = StudentUiState.idle;
    _students = [];
    _fromOfflineCache = false;
    notifyListeners();
  }
}
