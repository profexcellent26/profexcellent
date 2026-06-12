import 'package:hive_flutter/hive_flutter.dart';

/// Persists last successful Students API JSON payloads for offline read.
class StudentLocalCache {
  StudentLocalCache(this._box);

  static const boxName = 'prof_students_cache';

  final Box<String> _box;

  String _listKey(
    int page,
    int perPage,
    String? search,
    String? classId,
    String? status,
  ) =>
      'list_${page}_$perPage'
      '_${search ?? ''}'
      '_${classId ?? ''}'
      '_${status ?? ''}';

  void saveStudentsList(
    int page,
    int perPage,
    String? search,
    String? classId,
    String? status,
    String responseBody,
  ) {
    _box.put(
      _listKey(page, perPage, search, classId, status),
      responseBody,
    );
  }

  String? readStudentsList(
    int page,
    int perPage,
    String? search,
    String? classId,
    String? status,
  ) =>
      _box.get(_listKey(page, perPage, search, classId, status));

  void saveStudentDetail(String id, String responseBody) {
    _box.put('detail_$id', responseBody);
  }

  String? readStudentDetail(String id) => _box.get('detail_$id');

  void saveClasses(String? academicYear, String responseBody) {
    _box.put('classes_${academicYear ?? 'all'}', responseBody);
  }

  String? readClasses(String? academicYear) =>
      _box.get('classes_${academicYear ?? 'all'}');
}
