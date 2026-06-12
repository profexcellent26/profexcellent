import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/exams/data/exam_marks_draft_store.dart';
import 'package:profexcellent/features/shared/exams/data/models/academic_period_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_result_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/grade_scale_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/gradebook_summary_model.dart';
import 'package:profexcellent/features/shared/exams/data/repositories/exam_repository.dart';

enum ExamUiState { idle, loading, loaded, error, empty }

class ExamProvider extends ChangeNotifier {
  ExamProvider(this._repository, [ExamMarksDraftStore? draftStore])
      : _draft = draftStore ?? ExamMarksDraftStore();

  final ExamRepository _repository;
  final ExamMarksDraftStore _draft;

  ExamUiState _state = ExamUiState.idle;
  ExamUiState get state => _state;

  String? _errorKey;
  String? get errorKey => _errorKey;

  List<ExamModel> _exams = [];
  List<ExamModel> get exams => List.unmodifiable(_exams);

  List<ExamModel> _upcoming = [];
  List<ExamModel> get upcoming => List.unmodifiable(_upcoming);

  List<ExamResultModel> _results = [];
  List<ExamResultModel> get results => List.unmodifiable(_results);

  StudentGradebookModel? _studentGradebook;
  StudentGradebookModel? get studentGradebook => _studentGradebook;

  ClassGradebookOverviewModel? _classGradebook;
  ClassGradebookOverviewModel? get classGradebook => _classGradebook;

  List<AcademicPeriodModel> _periods = [];
  List<AcademicPeriodModel> get periods => List.unmodifiable(_periods);

  List<GradeScaleModel> _scales = [];
  List<GradeScaleModel> get scales => List.unmodifiable(_scales);

  void _setErr(String k) {
    _errorKey = k;
    _state = ExamUiState.error;
    notifyListeners();
  }

  Future<void> loadExams({
    String? classId,
    String? subjectId,
    String? periodId,
    String? status,
  }) async {
    _state = ExamUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _exams = await _repository.fetchExams(
        classId: classId,
        subjectId: subjectId,
        periodId: periodId,
        status: status,
      );
      _state = _exams.isEmpty ? ExamUiState.empty : ExamUiState.loaded;
    } on ExamRepositoryException catch (e) {
      _exams = [];
      _setErr(e.messageKey);
    } catch (_) {
      _exams = [];
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadUpcomingExams(String schoolId, {int days = 7}) async {
    try {
      _upcoming = await _repository.fetchUpcomingExams(
        schoolId: schoolId,
        days: days,
      );
    } catch (_) {
      _upcoming = [];
    }
    notifyListeners();
  }

  Future<void> createExam(ExamModel exam) async {
    try {
      await _repository.createExam(exam);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> updateExam(String id, ExamModel exam) async {
    try {
      await _repository.updateExam(id, exam);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> deleteExam(String id) async {
    try {
      await _repository.deleteExam(id);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadExamResults(String examId) async {
    _state = ExamUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _results = await _repository.fetchExamResults(examId);
      _state = _results.isEmpty ? ExamUiState.empty : ExamUiState.loaded;
    } on ExamRepositoryException catch (e) {
      _results = [];
      _setErr(e.messageKey);
    } catch (_) {
      _results = [];
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> bulkSaveResults(
    String examId,
    List<Map<String, dynamic>> rows,
  ) async {
    try {
      await _repository.bulkSaveResults(examId, rows);
      await _draft.clearDraft(examId);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> publishResults(String examId) async {
    try {
      await _repository.publishResults(examId);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadStudentGradebook(
    String studentId, {
    String? periodId,
    String? academicYear,
  }) async {
    _state = ExamUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _studentGradebook = await _repository.fetchStudentGradebook(
        studentId,
        periodId: periodId,
        academicYear: academicYear,
      );
      _state = ExamUiState.loaded;
    } on ExamRepositoryException catch (e) {
      _studentGradebook = null;
      _setErr(e.messageKey);
    } catch (_) {
      _studentGradebook = null;
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadClassGradebook(String classId, {String? periodId}) async {
    _state = ExamUiState.loading;
    _errorKey = null;
    notifyListeners();
    try {
      _classGradebook = await _repository.fetchClassGradebook(
        classId,
        periodId: periodId,
      );
      _state = ExamUiState.loaded;
    } on ExamRepositoryException catch (e) {
      _classGradebook = null;
      _setErr(e.messageKey);
    } catch (_) {
      _classGradebook = null;
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> computeGradebook(String classId, String periodId) async {
    try {
      await _repository.computeGradebook(
        classId: classId,
        periodId: periodId,
      );
      await loadClassGradebook(classId, periodId: periodId);
    } on ExamRepositoryException catch (e) {
      _setErr(e.messageKey);
    } catch (_) {
      _setErr('app.error.generic');
    }
    notifyListeners();
  }

  Future<void> loadPeriods() async {
    try {
      _periods = await _repository.fetchAcademicPeriods();
    } on ExamRepositoryException catch (e) {
      _periods = [];
      _errorKey = e.messageKey;
    } catch (_) {
      _periods = [];
    }
    notifyListeners();
  }

  Future<void> loadGradeScales() async {
    try {
      _scales = await _repository.fetchGradeScales();
    } catch (_) {
      _scales = [];
    }
    notifyListeners();
  }

  Future<void> saveMarksDraft(String examId, List<Map<String, dynamic>> rows) {
    return _draft.saveDraft(examId, rows);
  }

  Future<List<Map<String, dynamic>>> loadMarksDraft(String examId) {
    return _draft.loadDraft(examId);
  }

  Future<void> exportClassGradebookPdf(String classId, {String? periodId}) {
    return _repository.openClassGradebookPdf(
      classId: classId,
      periodId: periodId,
    );
  }
}
