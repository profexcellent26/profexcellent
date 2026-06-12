import 'package:flutter/foundation.dart';

import '../../groups/services/groups_service.dart';
import '../../students/services/students_service.dart';
import '../services/attendance_service.dart';

enum SheetAttStatus { present, late, absent }

class AttendanceScreenController extends ChangeNotifier {
  AttendanceScreenController(this._groups, this._students, this._attendance);

  final GroupsService _groups;
  final StudentsService _students;
  final AttendanceService _attendance;

  bool isLoading = false;
  String? error;
  List<({int id, String name})> groupChoices = const [];
  int? selectedGroupId;
  List<StudentDto> students = const [];
  final Map<int, SheetAttStatus> statusByStudentId = {};
  DateTime sessionDate = DateTime.now();
  bool saving = false;

  Future<void> loadData() async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      final raw = await _groups.list();
      groupChoices = raw
          .whereType<Map<String, dynamic>>()
          .map((g) => (id: ((g['id'] as num?) ?? 0).toInt(), name: (g['nom'] as String?) ?? ''))
          .where((g) => g.id > 0)
          .toList(growable: false);
      if (selectedGroupId == null && groupChoices.isNotEmpty) {
        selectedGroupId = groupChoices.first.id;
      }
      await _reloadStudents();
    } catch (e) {
      error = e.toString();
      groupChoices = const [];
      students = const [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setGroup(int? id) async {
    selectedGroupId = id;
    await _reloadStudents();
    notifyListeners();
  }

  Future<void> _reloadStudents() async {
    final gid = selectedGroupId;
    if (gid == null || gid <= 0) {
      students = const [];
      statusByStudentId.clear();
      return;
    }
    students = await _students.getStudents(groupId: gid);
    statusByStudentId.clear();
    for (final s in students) {
      statusByStudentId[s.id] = SheetAttStatus.present;
    }
    try {
      final marks = await _attendance.fetchMarks(groupId: gid, date: sessionDate);
      for (final row in marks) {
        final eid = (row['etudiant_id'] as num?)?.toInt();
        if (eid == null || eid <= 0) continue;
        final raw = (row['status'] as String?)?.toLowerCase() ?? 'present';
        statusByStudentId[eid] = switch (raw) {
          'late' => SheetAttStatus.late,
          'absent' => SheetAttStatus.absent,
          _ => SheetAttStatus.present,
        };
      }
    } catch (_) {
      // Keep defaults if GET unsupported or network fails
    }
  }

  void setStatus(int studentId, SheetAttStatus s) {
    statusByStudentId[studentId] = s;
    notifyListeners();
  }

  Future<void> setDate(DateTime d) async {
    sessionDate = d;
    await _reloadStudents();
    notifyListeners();
  }

  String _apiStatus(SheetAttStatus s) {
    switch (s) {
      case SheetAttStatus.late:
        return 'late';
      case SheetAttStatus.absent:
        return 'absent';
      case SheetAttStatus.present:
        return 'present';
    }
  }

  Future<void> save() async {
    final gid = selectedGroupId;
    if (gid == null || gid <= 0) {
      return;
    }
    saving = true;
    error = null;
    notifyListeners();
    try {
      final marks = students
          .map(
            (s) => {
              'etudiant_id': s.id,
              'status': _apiStatus(statusByStudentId[s.id] ?? SheetAttStatus.present),
            },
          )
          .toList(growable: false);
      await _attendance.save(groupId: gid, date: sessionDate, marks: marks);
    } catch (e) {
      error = e.toString();
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
