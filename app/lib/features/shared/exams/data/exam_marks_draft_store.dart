import 'dart:convert';

import 'package:hive_flutter/hive_flutter.dart';

/// Local draft rows for mark entry (offline-friendly).
class ExamMarksDraftStore {
  static const boxName = 'prof_exam_marks_draft';

  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>(boxName);

  Future<void> saveDraft(String examId, List<Map<String, dynamic>> rows) async {
    final b = await _box();
    await b.put(examId, jsonEncode(rows));
  }

  Future<List<Map<String, dynamic>>> loadDraft(String examId) async {
    final b = await _box();
    final raw = b.get(examId);
    if (raw is! String) return [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return [];
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> clearDraft(String examId) async {
    final b = await _box();
    await b.delete(examId);
  }
}
