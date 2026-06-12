import 'package:flutter/foundation.dart';

@immutable
class ExamModel {
  const ExamModel({
    required this.id,
    required this.classId,
    required this.subjectId,
    required this.academicPeriodId,
    required this.name,
    required this.type,
    required this.date,
    this.startTime,
    this.endTime,
    this.roomId,
    this.durationMinutes,
    this.maxScore = 20,
    this.weightPercentage = 100,
    this.status = 'scheduled',
    this.className,
    this.subjectName,
    this.subjectColorHex,
    this.studentCount = 0,
    this.pendingGradesCount = 0,
  });

  final String id;
  final String classId;
  final String subjectId;
  final String academicPeriodId;
  final String name;
  final String type;
  final String date;
  final String? startTime;
  final String? endTime;
  final String? roomId;
  final int? durationMinutes;
  final double maxScore;
  final double weightPercentage;
  final String status;
  final String? className;
  final String? subjectName;
  final String? subjectColorHex;
  final int studentCount;
  final int pendingGradesCount;

  bool get needsGrades =>
      status == 'completed' && pendingGradesCount > 0;

  factory ExamModel.fromJson(Map<String, dynamic> json) {
    return ExamModel(
      id: '${json['id'] ?? ''}',
      classId: '${json['class_id'] ?? ''}',
      subjectId: '${json['subject_id'] ?? ''}',
      academicPeriodId: '${json['academic_period_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'exam'}',
      date: '${json['date'] ?? json['exam_date'] ?? ''}',
      startTime: json['start_time']?.toString(),
      endTime: json['end_time']?.toString(),
      roomId: json['room_id']?.toString(),
      durationMinutes: int.tryParse('${json['duration_minutes'] ?? ''}'),
      maxScore: double.tryParse('${json['max_score'] ?? 20}') ?? 20,
      weightPercentage:
          double.tryParse('${json['weight_percentage'] ?? 100}') ?? 100,
      status: '${json['status'] ?? 'scheduled'}',
      className: json['class_name']?.toString(),
      subjectName: json['subject_name']?.toString(),
      subjectColorHex: json['subject_color_hex']?.toString(),
      studentCount: int.tryParse('${json['student_count'] ?? 0}') ?? 0,
      pendingGradesCount:
          int.tryParse('${json['pending_grades_count'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'class_id': classId,
        'subject_id': subjectId,
        'academic_period_id': academicPeriodId,
        'name': name,
        'type': type,
        'exam_date': date,
        if (startTime != null) 'start_time': startTime,
        if (endTime != null) 'end_time': endTime,
        if (roomId != null) 'room_id': roomId,
        if (durationMinutes != null) 'duration_minutes': durationMinutes,
        'max_score': maxScore,
        'weight_percentage': weightPercentage,
        'status': status,
      };
}
