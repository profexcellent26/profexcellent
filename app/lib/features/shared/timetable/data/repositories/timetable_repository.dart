import 'dart:convert';

import 'package:profexcellent/common/utils/constants.dart';
import 'package:profexcellent/common/utils/http_handler.dart';
import 'package:profexcellent/features/shared/timetable/data/models/room_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_change_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_conflict_model.dart';
import 'package:profexcellent/features/shared/timetable/data/models/timetable_slot_model.dart';

class TimetableRepositoryException implements Exception {
  TimetableRepositoryException(this.messageKey);
  final String messageKey;
}

class TimetableRepository {
  String get _b => Constants.baseUrl;

  List<T> _list<T>(
    Map<String, dynamic> map,
    String key,
    T Function(Map<String, dynamic>) parse,
  ) {
    final data = map['data'];
    dynamic raw = data is Map ? data[key] ?? data['items'] : data;
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => parse(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<SubjectModel>> fetchSubjects() async {
    final res = await httpGetWithToken('${_b}subjects');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'subjects', SubjectModel.fromJson);
  }

  Future<void> createSubject(SubjectModel s) async {
    final res = await httpPostWithToken('${_b}subjects', s.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<void> updateSubject(String id, SubjectModel s) async {
    final res = await httpPutWithToken('${_b}subjects/$id', s.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<void> deleteSubject(String id) async {
    final res = await httpDeleteWithToken('${_b}subjects/$id', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<List<RoomModel>> fetchRooms() async {
    final res = await httpGetWithToken('${_b}rooms');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'rooms', RoomModel.fromJson);
  }

  Future<void> createRoom(RoomModel r) async {
    final res = await httpPostWithToken('${_b}rooms', r.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<void> updateRoom(String id, RoomModel r) async {
    final res = await httpPutWithToken('${_b}rooms/$id', r.toJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<void> deleteRoom(String id) async {
    final res = await httpDeleteWithToken('${_b}rooms/$id', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<List<TimetableSlotModel>> fetchTimetable({
    String? classId,
    String? teacherId,
    String? studentId,
    String? academicYear,
  }) async {
    final qp = <String, String>{
      if (classId != null && classId.isNotEmpty) 'class_id': classId,
      if (teacherId != null && teacherId.isNotEmpty) 'teacher_id': teacherId,
      if (studentId != null && studentId.isNotEmpty) 'student_id': studentId,
      if (academicYear != null && academicYear.isNotEmpty)
        'academic_year': academicYear,
    };
    final uri = Uri.parse('${_b}timetable').replace(queryParameters: qp);
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'slots', TimetableSlotModel.fromJson);
  }

  Future<List<TimetableSlotModel>> fetchTeacherTimetable(String teacherId) async {
    final res = await httpGetWithToken('${_b}timetable/teacher/$teacherId');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'slots', TimetableSlotModel.fromJson);
  }

  Future<List<TimetableSlotModel>> fetchStudentTimetable(String studentId) async {
    final res = await httpGetWithToken('${_b}timetable/student/$studentId');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'slots', TimetableSlotModel.fromJson);
  }

  Future<String?> addSlot(TimetableSlotModel slot) async {
    final res = await httpPostWithToken('${_b}timetable/slots', slot.toApiJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    final d = map['data'];
    if (d is Map) return d['id']?.toString();
    return null;
  }

  Future<void> updateSlot(String id, TimetableSlotModel slot) async {
    final res =
        await httpPutWithToken('${_b}timetable/slots/$id', slot.toApiJson());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<void> deleteSlot(String id) async {
    final res = await httpDeleteWithToken('${_b}timetable/slots/$id', {});
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<List<TimetableConflictModel>> validateSlot(TimetableSlotModel slot) async {
    final res = await httpPostWithToken(
      '${_b}timetable/validate',
      slot.toApiJson(),
    );
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic>) {
      throw TimetableRepositoryException('app.error.server');
    }
    if (map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    final data = map['data'];
    final raw = data is Map ? data['conflicts'] : null;
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((e) => TimetableConflictModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<List<int>> exportClassTimetablePdf(String classId) async {
    final res = await httpGetWithToken('${_b}timetable/$classId/pdf');
    if (res.statusCode != 200) {
      throw TimetableRepositoryException('app.error.generic');
    }
    final ct = res.headers['content-type'] ?? '';
    if (ct.contains('application/json')) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return res.bodyBytes;
  }

  Future<void> assignSubstitute({
    required String slotId,
    required DateTime changeDate,
    required String substituteTeacherId,
    String? reason,
  }) async {
    final res = await httpPostWithToken('${_b}timetable/substitution', {
      'slot_id': slotId,
      'change_date': changeDate.toIso8601String().split('T').first,
      'substitute_teacher_id': substituteTeacherId,
      if (reason != null) 'reason': reason,
    });
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
  }

  Future<List<TimetableChangeModel>> fetchSubstitutions(DateTime date) async {
    final d = date.toIso8601String().split('T').first;
    final uri = Uri.parse('${_b}timetable/substitutions').replace(
      queryParameters: {'date': d},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'changes', TimetableChangeModel.fromJson);
  }

  Future<List<TimetableSlotModel>> fetchSlotsForDate(DateTime date) async {
    final d = date.toIso8601String().split('T').first;
    final uri = Uri.parse('${_b}timetable').replace(
      queryParameters: {'date': d},
    );
    final res = await httpGetWithToken(uri.toString());
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      throw TimetableRepositoryException('app.error.generic');
    }
    return _list(map, 'slots', TimetableSlotModel.fromJson);
  }

  /// Staff pickers (name + id) for dropdowns.
  Future<List<({String id, String name})>> fetchStaffPickers() async {
    final res = await httpGetWithToken('${_b}teachers');
    final map = jsonDecode(res.body);
    if (map is! Map<String, dynamic> || map['success'] != true) {
      return [];
    }
    final data = map['data'];
    final list = data is Map
        ? (data['teachers'] ?? data['items'] ?? []) as dynamic
        : [];
    if (list is! List) return [];
    final out = <({String id, String name})>[];
    for (final e in list) {
      if (e is Map) {
        final m = Map<String, dynamic>.from(e);
        out.add((
          id: '${m['id'] ?? ''}',
          name: '${m['name'] ?? m['full_name'] ?? ''}',
        ));
      }
    }
    return out;
  }
}
