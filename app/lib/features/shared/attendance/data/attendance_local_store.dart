import 'package:hive_flutter/hive_flutter.dart';

/// Local cache for attendance notifications / parent dashboard badges.
class AttendanceLocalStore {
  static const boxName = 'prof_attendance_local';

  Future<Box<dynamic>> _box() => Hive.openBox<dynamic>(boxName);

  String _sessionKey(String sessionId) => 'session_notify_$sessionId';

  String _todayStudentKey(String studentId, String isoDate) =>
      'today_status_${studentId}_$isoDate';

  Future<void> rememberParentsNotified(String sessionId, int count) async {
    final b = await _box();
    await b.put(_sessionKey(sessionId), count);
  }

  Future<int?> parentsNotifiedFor(String sessionId) async {
    final b = await _box();
    final v = b.get(_sessionKey(sessionId));
    if (v is int) return v;
    return null;
  }

  Future<void> cacheStudentDayStatus({
    required String studentId,
    required String isoDate,
    required String status,
  }) async {
    final b = await _box();
    await b.put(_todayStudentKey(studentId, isoDate), status);
  }

  Future<String?> readTodayStatus(String studentId, String isoDate) async {
    final b = await _box();
    final v = b.get(_todayStudentKey(studentId, isoDate));
    return v?.toString();
  }
}
