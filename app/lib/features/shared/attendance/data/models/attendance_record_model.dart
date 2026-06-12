import 'package:flutter/foundation.dart';

@immutable
class AttendanceRecordModel {
  const AttendanceRecordModel({
    required this.id,
    required this.sessionId,
    required this.studentId,
    required this.status,
    this.arrivalTime,
    this.excuseReason,
    this.parentNotified = false,
  });

  final String id;
  final String sessionId;
  final String studentId;
  final String status;
  final String? arrivalTime;
  final String? excuseReason;
  final bool parentNotified;

  factory AttendanceRecordModel.fromJson(Map<String, dynamic> json) {
    return AttendanceRecordModel(
      id: '${json['id'] ?? ''}',
      sessionId: '${json['session_id'] ?? ''}',
      studentId: '${json['student_id'] ?? ''}',
      status: '${json['status'] ?? 'present'}',
      arrivalTime: json['arrival_time']?.toString(),
      excuseReason: json['excuse_reason']?.toString(),
      parentNotified: json['parent_notified'] == true || json['parent_notified'] == 1,
    );
  }

  Map<String, dynamic> toMarkPayload() {
    return {
      'student_id': studentId,
      'status': status,
      if (arrivalTime != null && arrivalTime!.isNotEmpty) 'arrival_time': arrivalTime,
      if (excuseReason != null && excuseReason!.isNotEmpty) 'excuse': excuseReason,
    };
  }
}
