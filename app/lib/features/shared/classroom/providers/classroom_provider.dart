import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/shared/classroom/data/models/annotation_model.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_file_model.dart';
import 'package:profexcellent/features/shared/classroom/data/models/lesson_model.dart';
import 'package:profexcellent/features/shared/classroom/data/repositories/classroom_repository.dart';

enum ClassroomUiState { idle, loading, loaded, error }

enum DrawTool { pen, eraser, none }

class ClassroomProvider extends ChangeNotifier {
  ClassroomProvider(this._repository);

  final ClassroomRepository _repository;

  // ─── Lessons list ───────────────────────────────────────────────────────────
  ClassroomUiState _state = ClassroomUiState.idle;
  ClassroomUiState get state => _state;

  String? _error;
  String? get error => _error;

  List<LessonModel> _lessons = [];
  List<LessonModel> get lessons => List.unmodifiable(_lessons);

  LessonModel? _currentLesson;
  LessonModel? get currentLesson => _currentLesson;

  // ─── Files ──────────────────────────────────────────────────────────────────
  List<LessonFileModel> _files = [];
  List<LessonFileModel> get files => List.unmodifiable(_files);
  bool _filesLoading = false;
  bool get filesLoading => _filesLoading;
  double _uploadProgress = 0;
  double get uploadProgress => _uploadProgress;

  // ─── Annotations / drawing ──────────────────────────────────────────────────
  final Map<int, List<AnnotationStroke>> _strokesByPage = {};
  AnnotationStroke? _activeStroke;
  bool _annotationsDirty = false;

  DrawTool _drawTool = DrawTool.none;
  DrawTool get drawTool => _drawTool;

  Color _penColor = const Color(0xFFEF4444);
  Color get penColor => _penColor;

  double _penWidth = 3.0;
  double get penWidth => _penWidth;

  int _currentPage = 1;
  int get currentPage => _currentPage;

  List<AnnotationStroke> get currentPageStrokes =>
      List.unmodifiable(_strokesByPage[_currentPage] ?? []);

  // ─── Gamification ───────────────────────────────────────────────────────────
  bool _timerRunning = false;
  bool get timerRunning => _timerRunning;

  int _timerSeconds = 0;
  int get timerSeconds => _timerSeconds;

  int _timerTarget = 300;
  int get timerTarget => _timerTarget;

  // ────────────────────────────────────────────────────────────────────────────

  Future<LessonModel?> createLesson({
    required String classId,
    required String title,
    String? description,
    String? pdfUrl,
    String? videoUrl,
  }) async {
    try {
      final lesson = await _repository.createLesson({
        'class_id': classId,
        'subject_id': '',
        'title': title,
        'description': description ?? '',
        'pdf_url': pdfUrl ?? '',
        'video_url': videoUrl ?? '',
      });
      _lessons = [lesson, ..._lessons];
      notifyListeners();
      return lesson;
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      notifyListeners();
      return null;
    }
  }

  Future<LessonModel?> updateLesson({
    required String lessonId,
    required String title,
    String? description,
    String? pdfUrl,
    String? videoUrl,
  }) async {
    try {
      final updated = await _repository.updateLesson(lessonId, {
        'title': title,
        'description': description ?? '',
        'pdf_url': pdfUrl ?? '',
        'video_url': videoUrl ?? '',
      });
      _lessons = _lessons.map((l) => l.id == lessonId ? updated : l).toList();
      if (_currentLesson?.id == lessonId) _currentLesson = updated;
      notifyListeners();
      return updated;
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      notifyListeners();
      return null;
    }
  }

  Future<void> loadLessons({
    String? classId,
    String? subjectId,
    String? search,
  }) async {
    _state = ClassroomUiState.loading;
    _error = null;
    notifyListeners();
    try {
      _lessons = await _repository.fetchLessons(
        classId: classId,
        subjectId: subjectId,
        search: search,
      );
      _state = ClassroomUiState.loaded;
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      _state = ClassroomUiState.error;
    } finally {
      notifyListeners();
    }
  }

  Future<void> openLesson(String lessonId) async {
    _state = ClassroomUiState.loading;
    _strokesByPage.clear();
    _currentPage = 1;
    notifyListeners();
    try {
      _currentLesson = await _repository.fetchLesson(lessonId);
      await _loadAnnotationForPage(_currentPage);
      _state = ClassroomUiState.loaded;
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      _state = ClassroomUiState.error;
    } finally {
      notifyListeners();
    }
  }

  Future<void> changePage(int page) async {
    if (_annotationsDirty) await _saveAnnotationForPage(_currentPage);
    _currentPage = page;
    _annotationsDirty = false;
    if (!_strokesByPage.containsKey(page)) {
      await _loadAnnotationForPage(page);
    }
    notifyListeners();
  }

  // ─── Files ──────────────────────────────────────────────────────────────────

  Future<void> loadFiles(String lessonId) async {
    _filesLoading = true;
    notifyListeners();
    try {
      _files = await _repository.fetchFiles(lessonId);
    } on ClassroomRepositoryException {
      _files = [];
    } finally {
      _filesLoading = false;
      notifyListeners();
    }
  }

  Future<bool> uploadFile(
      String lessonId, String path, String name) async {
    _uploadProgress = 0;
    notifyListeners();
    try {
      final file = await _repository.uploadFile(
        lessonId,
        path,
        name,
        onSendProgress: (sent, total) {
          if (total > 0) {
            _uploadProgress = sent / total;
            notifyListeners();
          }
        },
      );
      _files = [file, ..._files];
      notifyListeners();
      return true;
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      notifyListeners();
      return false;
    }
  }

  Future<void> deleteFile(String fileId) async {
    try {
      await _repository.deleteFile(fileId);
      _files = _files.where((f) => f.id != fileId).toList();
      notifyListeners();
    } on ClassroomRepositoryException catch (e) {
      _error = e.messageKey;
      notifyListeners();
    }
  }

  // ─── Drawing ────────────────────────────────────────────────────────────────

  void setDrawTool(DrawTool tool) {
    _drawTool = tool;
    notifyListeners();
  }

  void setPenColor(Color color) {
    _penColor = color;
    notifyListeners();
  }

  void setPenWidth(double width) {
    _penWidth = width;
    notifyListeners();
  }

  void startStroke(Offset point) {
    if (_drawTool == DrawTool.none) return;
    _activeStroke = AnnotationStroke(
      points: [point],
      color: _drawTool == DrawTool.eraser
          ? const Color(0x00000000)
          : _penColor,
      strokeWidth: _drawTool == DrawTool.eraser ? _penWidth * 4 : _penWidth,
      isEraser: _drawTool == DrawTool.eraser,
    );
    _annotationsDirty = true;
    notifyListeners();
  }

  void continueStroke(Offset point) {
    if (_activeStroke == null) return;
    final updated = AnnotationStroke(
      points: [..._activeStroke!.points, point],
      color: _activeStroke!.color,
      strokeWidth: _activeStroke!.strokeWidth,
      isEraser: _activeStroke!.isEraser,
    );
    _activeStroke = updated;
    notifyListeners();
  }

  void endStroke() {
    if (_activeStroke == null) return;
    _strokesByPage[_currentPage] = [
      ...(_strokesByPage[_currentPage] ?? []),
      _activeStroke!,
    ];
    _activeStroke = null;
    notifyListeners();
  }

  void undoLastStroke() {
    final strokes = _strokesByPage[_currentPage];
    if (strokes != null && strokes.isNotEmpty) {
      _strokesByPage[_currentPage] = strokes.sublist(0, strokes.length - 1);
      _annotationsDirty = true;
      notifyListeners();
    }
  }

  void clearPage() {
    _strokesByPage[_currentPage] = [];
    _annotationsDirty = true;
    notifyListeners();
  }

  Future<void> saveCurrentAnnotations() async {
    if (_annotationsDirty) {
      await _saveAnnotationForPage(_currentPage);
    }
  }

  AnnotationStroke? get activeStroke => _activeStroke;

  // ─── Private helpers ────────────────────────────────────────────────────────

  Future<void> _loadAnnotationForPage(int page) async {
    if (_currentLesson == null) return;
    try {
      final annotation =
          await _repository.fetchAnnotation(_currentLesson!.id, page);
      if (annotation != null) {
        _strokesByPage[page] = annotation.strokes;
      } else {
        _strokesByPage[page] = [];
      }
    } catch (_) {
      _strokesByPage[page] = [];
    }
  }

  Future<void> _saveAnnotationForPage(int page) async {
    if (_currentLesson == null) return;
    final strokes = _strokesByPage[page] ?? [];
    final annotation = AnnotationModel(
      id: '',
      lessonId: _currentLesson!.id,
      page: page,
      strokes: strokes,
    );
    try {
      await _repository.saveAnnotation(annotation);
      _annotationsDirty = false;
    } catch (_) {}
  }

  // ─── Timer ──────────────────────────────────────────────────────────────────

  void setTimerTarget(int seconds) {
    _timerTarget = seconds;
    _timerSeconds = 0;
    notifyListeners();
  }

  void tickTimer() {
    if (!_timerRunning) return;
    _timerSeconds++;
    if (_timerSeconds >= _timerTarget) {
      _timerRunning = false;
    }
    notifyListeners();
  }

  void startTimer() {
    _timerRunning = true;
    _timerSeconds = 0;
    notifyListeners();
  }

  void pauseTimer() {
    _timerRunning = false;
    notifyListeners();
  }

  void resetTimer() {
    _timerRunning = false;
    _timerSeconds = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    super.dispose();
  }
}
