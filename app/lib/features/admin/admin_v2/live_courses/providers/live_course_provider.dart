import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/admin/admin_v2/live_courses/data/repositories/live_course_repository.dart';

class LiveCourseProvider extends ChangeNotifier {
  LiveCourseProvider(this._repo);
  final LiveCourseRepository _repo;

  bool loading = false;
  bool isStarting = false;
  String? error;
  List<Map<String, dynamic>> courses = [];
  Map<String, dynamic>? selectedCourse;
  int currentPage = 1;
  int lastPage = 1;
  bool hasMore = false;
  String? statusFilter;

  Future<void> load({
    String? status,
    int page = 1,
    int? teacherId,
    int? niveauId,
    bool append = false,
  }) async {
    loading = true;
    error = null;
    statusFilter = status;
    notifyListeners();
    try {
      final data = await _repo.getLiveCourses(
        status: status,
        page: page,
        teacherId: teacherId,
        niveauId: niveauId,
      );
      final raw = data['data'];
      final meta = data['meta'];
      final lp = meta is Map ? (meta['last_page'] as num?)?.toInt() ?? 1 : 1;
      lastPage = lp;
      currentPage = page;
      hasMore = page < lastPage;
      if (raw is List) {
        final next =
            raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        courses = append ? [...courses, ...next] : next;
      } else {
        courses = [];
      }
    } catch (_) {
      error = 'app.error.server';
      courses = [];
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadById(String id) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _repo.getLiveCourseById(id);
      final lc = data['live_course'];
      if (lc is Map) {
        selectedCourse = Map<String, dynamic>.from(lc);
      } else {
        selectedCourse = null;
      }
    } catch (_) {
      error = 'app.error.server';
      selectedCourse = null;
    }
    loading = false;
    notifyListeners();
  }

  Future<void> createLive(Map<String, dynamic> data,
      {String? thumbnailPath}) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repo.createLiveCourse(data, thumbnailPath: thumbnailPath);
    } catch (_) {
      error = 'app.error.server';
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> update(String id, Map<String, dynamic> data) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repo.updateLiveCourse(id, data);
    } catch (_) {
      error = 'app.error.server';
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> delete(String id) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _repo.deleteLiveCourse(id);
    } catch (_) {
      error = 'app.error.server';
      rethrow;
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> enroll(String id) => _repo.enrollInCourse(id);

  Future<void> start(String id) async {
    isStarting = true;
    notifyListeners();
    try {
      await _repo.startCourse(id);
    } finally {
      isStarting = false;
      notifyListeners();
    }
  }

  Future<void> end(String id) async {
    isStarting = true;
    notifyListeners();
    try {
      await _repo.endCourse(id);
    } finally {
      isStarting = false;
      notifyListeners();
    }
  }
}
