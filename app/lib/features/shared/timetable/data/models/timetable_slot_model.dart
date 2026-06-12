import 'package:flutter/foundation.dart';

@immutable
class TimetableSlotModel {
  const TimetableSlotModel({
    required this.id,
    required this.schoolId,
    required this.classId,
    required this.subjectId,
    this.teacherId,
    this.roomId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.academicYear,
    this.semester,
    this.subjectName,
    this.teacherName,
    this.roomName,
    this.className,
    this.colorHex,
    this.hasSubstitution = false,
  });

  final String id;
  final String schoolId;
  final String classId;
  final String subjectId;
  final String? teacherId;
  final String? roomId;
  final int dayOfWeek;
  final String startTime;
  final String endTime;
  final String academicYear;
  final String? semester;
  final String? subjectName;
  final String? teacherName;
  final String? roomName;
  final String? className;
  final String? colorHex;
  final bool hasSubstitution;

  factory TimetableSlotModel.fromJson(Map<String, dynamic> json) {
    return TimetableSlotModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      classId: '${json['class_id'] ?? ''}',
      subjectId: '${json['subject_id'] ?? ''}',
      teacherId: json['teacher_id']?.toString(),
      roomId: json['room_id']?.toString(),
      dayOfWeek: int.tryParse('${json['day_of_week'] ?? 1}') ?? 1,
      startTime: _normalizeTime(json['start_time']),
      endTime: _normalizeTime(json['end_time']),
      academicYear: '${json['academic_year'] ?? ''}',
      semester: json['semester']?.toString(),
      subjectName: json['subject_name']?.toString(),
      teacherName: json['teacher_name']?.toString(),
      roomName: json['room_name']?.toString(),
      className: json['class_name']?.toString(),
      colorHex: json['color_hex']?.toString(),
      hasSubstitution: json['has_substitution'] == true ||
          json['substitution'] == true,
    );
  }

  static String _normalizeTime(dynamic v) {
    if (v == null) return '08:00';
    final s = v.toString();
    if (s.length >= 5) return s.substring(0, 5);
    return s;
  }

  Map<String, dynamic> toApiJson() => {
        'class_id': classId,
        'subject_id': subjectId,
        if (teacherId != null) 'teacher_id': teacherId,
        if (roomId != null) 'room_id': roomId,
        'day_of_week': dayOfWeek,
        'start_time': startTime,
        'end_time': endTime,
        'academic_year': academicYear,
        if (semester != null) 'semester': semester,
      };
}
