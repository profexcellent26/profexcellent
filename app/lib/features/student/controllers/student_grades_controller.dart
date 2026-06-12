import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/services/student_grades_service.dart';

class StudentGradesController extends ChangeNotifier {
  StudentGradesController(this._service);

  final StudentGradesService _service;

  double? overallAverage;
  List<Map<String, dynamic>> subjects = [];
  bool isLoading = false;
  Object? error;

  Future<void> loadGrades() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _service.getGrades();
      _apply(data);
      error = null;
    } catch (e) {
      error = e;
      overallAverage = null;
      subjects = [];
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final data = await _service.getGrades();
      _apply(data);
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  void _apply(Map<String, dynamic> data) {
    final oa = data['overall_average'];
    if (oa == null) {
      overallAverage = null;
    } else if (oa is num) {
      overallAverage = oa.toDouble();
    } else {
      overallAverage = double.tryParse('$oa');
    }
    final subs = data['subjects'];
    if (subs is List) {
      subjects = subs
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else {
      subjects = [];
    }
  }
}
