import 'package:flutter/foundation.dart';

@immutable
class AttendanceSessionModel {
  const AttendanceSessionModel({
    required this.id,
    required this.classId,
    required this.teacherId,
    this.subjectId,
    required this.date,
    this.startTime,
    this.endTime,
    this.type = 'daily',
    this.status = 'open',
    this.className,
  });

  final String id;
  final String classId;
  final String teacherId;
  final String? subjectId;
  final String date;
  final String? startTime;
  final String? endTime;
  final String type;
  final String status;
  final String? className;

  factory AttendanceSessionModel.fromJson(Map<String, dynamic> json) {
    return AttendanceSessionModel(
      id: '${json['id'] ?? ''}',
      classId: '${json['class_id'] ?? ''}',
      teacherId: '${json['teacher_id'] ?? ''}',
      subjectId: json['subject_id']?.toString(),
      date: '${json['date'] ?? json['session_date'] ?? ''}',
      startTime: json['start_time']?.toString(),
      endTime: json['end_time']?.toString(),
      type: '${json['type'] ?? 'daily'}',
      status: '${json['status'] ?? 'open'}',
      className: json['class_name']?.toString(),
    );
  }
}
