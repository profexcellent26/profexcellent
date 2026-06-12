import 'package:flutter/foundation.dart';
import 'package:profexcellent/features/parent/models/child_model.dart';
import 'package:profexcellent/features/parent/models/parent_dashboard_model.dart';
import 'package:profexcellent/features/parent/services/parent_service.dart';

class ParentController extends ChangeNotifier {
  ParentController(this._service);

  final ParentService _service;

  ParentDashboardModel? dashboard;
  int? selectedChildId;
  bool isLoading = false;
  Object? error;

  ChildSummary? get selectedChild {
    if (dashboard == null || selectedChildId == null) return null;
    for (final c in dashboard!.children) {
      if (c.id == selectedChildId) return c;
    }
    return null;
  }

  Future<void> loadDashboard() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      dashboard = await _service.getDashboard();
      if (selectedChildId == null && dashboard!.children.isNotEmpty) {
        selectedChildId = dashboard!.children.first.id;
      } else if (selectedChildId != null) {
        final exists =
            dashboard!.children.any((c) => c.id == selectedChildId);
        if (!exists && dashboard!.children.isNotEmpty) {
          selectedChildId = dashboard!.children.first.id;
        }
      }
      error = null;
    } catch (e) {
      error = e;
      dashboard = null;
    }
    isLoading = false;
    notifyListeners();
  }

  void selectChild(int id) {
    selectedChildId = id;
    notifyListeners();
  }

  Future<void> refresh() => loadDashboard();
}
