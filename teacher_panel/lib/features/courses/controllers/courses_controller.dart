import 'package:flutter/foundation.dart';

import '../services/courses_service.dart';

class CoursesController extends ChangeNotifier {
  CoursesController(this._service);

  final CoursesService _service;

  bool _loading = false;
  Object? _error;
  List<CourseDto> _items = const [];

  bool get loading => _loading;
  Object? get error => _error;
  List<CourseDto> get items => _items;
  bool get isEmpty => !_loading && _error == null && _items.isEmpty;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _service.getCourses();
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> remove(int id) async {
    await _service.deleteCourse(id);
    await load();
  }
}

class CourseDetailController extends ChangeNotifier {
  CourseDetailController(this._service, this.courseId);

  final CoursesService _service;
  final int courseId;

  bool _loading = false;
  Object? _error;
  List<CourseLessonDto> _lessons = const [];

  bool get loading => _loading;
  Object? get error => _error;
  List<CourseLessonDto> get lessons => _lessons;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _lessons = await _service.getCourseDetails(courseId);
    } catch (e) {
      _error = e;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Optimistically reorder locally, then persist via API; reload from
  /// server on failure to keep state consistent.
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final updated = List<CourseLessonDto>.of(_lessons);
    final moved = updated.removeAt(oldIndex);
    updated.insert(newIndex, moved);
    _lessons = updated;
    notifyListeners();
    try {
      await _service.reorderLessons(courseId, _lessons.map((l) => l.lessonId).toList(growable: false));
    } catch (_) {
      await load();
      rethrow;
    }
  }

  Future<void> removeLesson(int lessonId) async {
    await _service.removeLesson(courseId, lessonId);
    await load();
  }
}
