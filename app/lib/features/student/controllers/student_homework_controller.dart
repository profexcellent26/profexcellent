import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/models/homework_model.dart';
import 'package:profexcellent/features/student/services/student_homework_service.dart';

/// Homework list + tab filters for `/student/homework`.
class StudentHomeworkController extends ChangeNotifier {
  StudentHomeworkController(this._service);

  final StudentHomeworkService _service;

  List<HomeworkModel> homework = [];
  bool isLoading = false;
  Object? error;

  /// `all` | `pending` | `submitted` | `overdue`
  String activeFilter = 'all';

  Future<void> loadHomework() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final rows = await _service.getHomework();
      homework = rows.map(HomeworkModel.fromApiListJson).toList();
      error = null;
    } catch (e) {
      error = e;
      homework = [];
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final rows = await _service.getHomework();
      homework = rows.map(HomeworkModel.fromApiListJson).toList();
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  void filterBy(String filter) {
    final f = filter.trim().toLowerCase();
    if (f == activeFilter) return;
    activeFilter = f;
    notifyListeners();
  }

  int countForFilter(String filter) {
    final f = filter.trim().toLowerCase();
    if (f == 'all') return homework.length;
    return homework.where((h) => h.status == f).length;
  }

  List<HomeworkModel> get filteredHomework {
    if (activeFilter == 'all') {
      return List<HomeworkModel>.from(homework);
    }
    return homework.where((h) => h.status == activeFilter).toList();
  }
}
