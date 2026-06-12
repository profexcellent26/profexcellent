import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';
import 'package:profexcellent/features/student/services/student_dashboard_service.dart';

class StudentDashboardController extends ChangeNotifier {
  StudentDashboardController(this._service);

  final StudentDashboardService _service;

  bool isLoading = false;
  Object? error;
  DashboardSummaryModel? summary;

  Future<void> loadSummary() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      summary = await _service.getDashboardSummary();
      error = null;
    } catch (e) {
      error = e;
      summary = null;
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    try {
      summary = await _service.getDashboardSummary();
      error = null;
    } catch (e) {
      error = e;
    }
    notifyListeners();
  }
}
