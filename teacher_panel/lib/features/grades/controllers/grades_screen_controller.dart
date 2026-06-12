import 'package:flutter/foundation.dart';

import '../../groups/services/groups_service.dart';
import '../../students/services/students_service.dart';
import '../services/grades_service.dart';

class GradeRow {
  GradeRow({
    required this.studentId,
    required this.name,
    required this.score,
    required this.comment,
  });

  final int studentId;
  final String name;
  double score;
  String comment;
}

class GradesScreenController extends ChangeNotifier {
  GradesScreenController(this._groups, this._students, this._grades);

  final GroupsService _groups;
  final StudentsService _students;
  final GradesService _grades;

  bool isLoading = false;
  String? error;
  List<({int id, String name})> groupChoices = const [];
  int? selectedGroupId;
  List<GradeRow> rows = [];
  String examLabel = 'Exam';
  String subjectLabel = 'General';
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
      await _reloadRows();
    } catch (e) {
      error = e.toString();
      rows = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setGroup(int? id) async {
    selectedGroupId = id;
    await _reloadRows();
    notifyListeners();
  }

  Future<void> _reloadRows() async {
    final gid = selectedGroupId;
    if (gid == null || gid <= 0) {
      rows = [];
      return;
    }
    final list = await _students.getStudents(groupId: gid);
    var gradeRows = const <Map<String, dynamic>>[];
    try {
      gradeRows = await _grades.listForGroup(gid);
    } catch (_) {
      gradeRows = const [];
    }
    final byStudent = <int, Map<String, dynamic>>{};
    for (final g in gradeRows) {
      final sid = (g['etudiant_id'] as num?)?.toInt();
      if (sid != null && sid > 0) {
        byStudent[sid] = g;
      }
    }
    if (gradeRows.isNotEmpty) {
      final first = gradeRows.first;
      final ex = (first['exam_label'] as String?)?.trim();
      final sj = (first['subject_label'] as String?)?.trim();
      if (ex != null && ex.isNotEmpty) examLabel = ex;
      if (sj != null && sj.isNotEmpty) subjectLabel = sj;
    }
    rows = list
        .map(
          (s) {
            final g = byStudent[s.id];
            final score = g != null
                ? ((g['score'] as num?)?.toDouble() ?? 0)
                : (s.avgGrade ?? 0);
            return GradeRow(
              studentId: s.id,
              name: s.fullName,
              score: score,
              comment: '',
            );
          },
        )
        .toList(growable: false);
  }

  void updateRow(int index, GradeRow r) {
    if (index < 0 || index >= rows.length) {
      return;
    }
    rows[index] = r;
    notifyListeners();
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
      final entries = rows
          .map(
            (r) => {
              'etudiant_id': r.studentId,
              'subject_label': subjectLabel,
              'exam_label': examLabel,
              'score': r.score,
              'max_score': 20.0,
            },
          )
          .toList(growable: false);
      await _grades.save(groupId: gid, entries: entries);
    } catch (e) {
      error = e.toString();
    } finally {
      saving = false;
      notifyListeners();
    }
  }
}
