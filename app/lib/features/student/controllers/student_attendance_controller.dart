import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/services/student_attendance_service.dart';

class StudentAttendanceController extends ChangeNotifier {
  StudentAttendanceController(this._service);

  final StudentAttendanceService _service;

  Map<String, dynamic> summary = {};
  List<Map<String, dynamic>> byMonth = [];
  bool isLoading = false;
  Object? error;

  Future<void> loadAttendance() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final data = await _service.getAttendance();
      _apply(data);
      error = null;
    } catch (e) {
      error = e;
      summary = {};
      byMonth = [];
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      final data = await _service.getAttendance();
      _apply(data);
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }

  void _apply(Map<String, dynamic> data) {
    final s = data['summary'];
    summary = s is Map ? Map<String, dynamic>.from(s) : {};
    final bm = data['by_month'];
    if (bm is List) {
      byMonth = bm
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else {
      byMonth = [];
    }
  }
}
