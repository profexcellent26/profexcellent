import 'package:flutter/foundation.dart';

import 'services/dashboard_service.dart';

/// Normalised dashboard summary (GET `/api/teacher/dashboard/summary`).
class DashboardSummary {
  const DashboardSummary({
    required this.totalGroups,
    required this.totalStudents,
    required this.lessonsPublished,
    required this.liveClassesThisMonth,
    required this.avgGrade,
    required this.recentGroups,
    required this.upcomingSessions,
    required this.recentAttendance,
  });

  final int totalGroups;
  final int totalStudents;
  final int lessonsPublished;
  final int liveClassesThisMonth;
  final double avgGrade;
  final List<Map<String, dynamic>> recentGroups;
  final List<Map<String, dynamic>> upcomingSessions;
  final List<Map<String, dynamic>> recentAttendance;

  static DashboardSummary empty() => const DashboardSummary(
        totalGroups: 0,
        totalStudents: 0,
        lessonsPublished: 0,
        liveClassesThisMonth: 0,
        avgGrade: 0,
        recentGroups: [],
        upcomingSessions: [],
        recentAttendance: [],
      );

  static DashboardSummary fromApi(Map<String, dynamic> raw) {
    int readInt(String k1, [String? k2]) {
      final v = raw[k1] ?? (k2 != null ? raw[k2] : null);
      if (v is num) {
        return v.toInt();
      }
      if (v is String) {
        return int.tryParse(v) ?? 0;
      }
      return 0;
    }

    double readDouble(String k1, [String? k2]) {
      final v = raw[k1] ?? (k2 != null ? raw[k2] : null);
      if (v is num) {
        return v.toDouble();
      }
      if (v is String) {
        return double.tryParse(v) ?? 0;
      }
      return 0;
    }

    List<Map<String, dynamic>> mapList(String key) {
      final v = raw[key];
      if (v is! List) {
        return const [];
      }
      return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(growable: false);
    }

    return DashboardSummary(
      totalGroups: readInt('total_groups', 'groups_count'),
      totalStudents: readInt('total_students', 'students_count'),
      lessonsPublished: readInt('lessons_published'),
      liveClassesThisMonth: readInt('live_classes_this_month'),
      avgGrade: readDouble('avg_grade'),
      recentGroups: mapList('recent_groups'),
      upcomingSessions: mapList('upcoming_sessions').isNotEmpty
          ? mapList('upcoming_sessions')
          : _legacyUpcoming(raw),
      recentAttendance: mapList('recent_attendance'),
    );
  }

  static List<Map<String, dynamic>> _legacyUpcoming(Map<String, dynamic> raw) {
    final live = raw['upcoming_live'];
    if (live is! List) {
      return const [];
    }
    return live.whereType<Map>().map((row) {
      final m = Map<String, dynamic>.from(row);
      return {
        'id': m['id'],
        'title': m['title'] ?? '',
        'starts_at': m['starts_at'] ?? '',
        'status': m['status'] ?? '',
        'group_name': m['group_name'] ?? '',
      };
    }).toList(growable: false);
  }
}

class DashboardController extends ChangeNotifier {
  DashboardController(this._service);

  final DashboardService _service;

  bool isLoading = false;
  String? error;
  DashboardSummary data = DashboardSummary.empty();

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final raw = await _service.summary();
      data = DashboardSummary.fromApi(raw);
    } catch (e) {
      error = e.toString();
      data = DashboardSummary.empty();
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }
}
