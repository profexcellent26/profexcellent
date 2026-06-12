import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/models/lesson_model.dart';
import 'package:profexcellent/features/student/services/student_lessons_service.dart';

/// Lesson list + filters for `/student/lessons`.
class StudentLessonsController extends ChangeNotifier {
  StudentLessonsController(this._service);

  final StudentLessonsService _service;

  List<LessonModel> lessons = [];
  bool isLoading = false;
  Object? error;

  /// `null` means “All groups”.
  String? selectedGroupFilter;

  /// Client-side filter from search field.
  String searchQuery = '';

  Future<void> loadLessons() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await _service.getLessons(
        groupId: selectedGroupFilter,
      );
      lessons = rows.map(LessonModel.fromStudentLessonsJson).toList();
      error = null;
    } catch (e) {
      error = e;
      lessons = [];
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> filterByGroup(String? groupId) async {
    selectedGroupFilter =
        groupId == null || groupId.isEmpty || groupId == 'all'
            ? null
            : groupId;
    await loadLessons();
  }

  Future<void> refresh() async {
    try {
      final rows = await _service.getLessons(groupId: selectedGroupFilter);
      lessons = rows.map(LessonModel.fromStudentLessonsJson).toList();
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  void setSearchQuery(String q) {
    searchQuery = q;
    notifyListeners();
  }

  /// Distinct groups present in the last loaded list (for chips).
  List<({String id, String name})> groupOptions() {
    final map = <String, String>{};
    for (final l in lessons) {
      final gid = l.groupId;
      final gn = l.groupName;
      if (gid != null && gn != null && gid.isNotEmpty) {
        map[gid] = gn;
      }
    }
    final entries =
        map.entries.map((e) => (id: e.key, name: e.value)).toList();
    entries.sort((a, b) => a.name.compareTo(b.name));
    return entries;
  }

  List<LessonModel> get filteredLessons {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) return List<LessonModel>.from(lessons);
    return lessons
        .where((l) {
          final title = (l.title ?? '').toLowerCase();
          final sub = (l.subjectName ?? '').toLowerCase();
          final teacher = (l.teacherName ?? '').toLowerCase();
          return title.contains(q) || sub.contains(q) || teacher.contains(q);
        })
        .toList();
  }
}
