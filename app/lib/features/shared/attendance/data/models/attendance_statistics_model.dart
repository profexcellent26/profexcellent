import 'package:flutter/foundation.dart';

import 'attendance_record_model.dart';

@immutable
class AttendanceCalendarDayModel {
  const AttendanceCalendarDayModel({
    required this.date,
    required this.status,
  });

  final String date;
  /// present | absent | late | excused | none
  final String status;

  factory AttendanceCalendarDayModel.fromJson(Map<String, dynamic> json) {
    return AttendanceCalendarDayModel(
      date: '${json['date'] ?? ''}',
      status: '${json['status'] ?? 'none'}',
    );
  }
}

@immutable
class StudentAttendanceStatisticsModel {
  const StudentAttendanceStatisticsModel({
    required this.presentPct,
    required this.absentPct,
    required this.latePct,
    required this.excusedPct,
    this.trend = 'stable',
    this.minimumPct = 75,
    this.alertPct = 80,
  });

  final double presentPct;
  final double absentPct;
  final double latePct;
  final double excusedPct;
  final String trend;
  final double minimumPct;
  final double alertPct;

  bool get belowThreshold => presentPct < minimumPct;
  bool get alertBand => presentPct < alertPct;

  factory StudentAttendanceStatisticsModel.fromJson(Map<String, dynamic> json) {
    double g(String k) =>
        double.tryParse('${json[k] ?? 0}') ?? 0;
    return StudentAttendanceStatisticsModel(
      presentPct: g('present_pct'),
      absentPct: g('absent_pct'),
      latePct: g('late_pct'),
      excusedPct: g('excused_pct'),
      trend: '${json['trend'] ?? 'stable'}',
      minimumPct: g('minimum_percentage'),
      alertPct: g('alert_at_percentage'),
    );
  }
}

@immutable
class ClassAttendanceSummaryModel {
  const ClassAttendanceSummaryModel({
    required this.classId,
    required this.className,
    required this.ratePct,
  });

  final String classId;
  final String className;
  final double ratePct;

  factory ClassAttendanceSummaryModel.fromJson(Map<String, dynamic> json) {
    return ClassAttendanceSummaryModel(
      classId: '${json['class_id'] ?? ''}',
      className: '${json['class_name'] ?? ''}',
      ratePct: double.tryParse('${json['rate_pct'] ?? json['attendance_rate'] ?? 0}') ?? 0,
    );
  }
}

@immutable
class AtRiskStudentModel {
  const AtRiskStudentModel({
    required this.studentId,
    required this.fullName,
    required this.ratePct,
    required this.className,
  });

  final String studentId;
  final String fullName;
  final double ratePct;
  final String className;

  factory AtRiskStudentModel.fromJson(Map<String, dynamic> json) {
    return AtRiskStudentModel(
      studentId: '${json['student_id'] ?? json['id'] ?? ''}',
      fullName: '${json['full_name'] ?? json['name'] ?? ''}',
      ratePct: double.tryParse('${json['rate_pct'] ?? 0}') ?? 0,
      className: '${json['class_name'] ?? ''}',
    );
  }
}

@immutable
class ClassAttendanceStudentRow {
  const ClassAttendanceStudentRow({
    required this.studentId,
    required this.firstName,
    required this.lastName,
    this.photoUrl,
    this.record,
  });

  final String studentId;
  final String firstName;
  final String lastName;
  final String? photoUrl;
  final AttendanceRecordModel? record;

  String get fullName => '$firstName $lastName'.trim();

  factory ClassAttendanceStudentRow.fromJson(Map<String, dynamic> json) {
    final st = json['student'] is Map
        ? Map<String, dynamic>.from(json['student'] as Map)
        : json;
    final rec = json['record'];
    return ClassAttendanceStudentRow(
      studentId: '${st['id'] ?? ''}',
      firstName: '${st['first_name'] ?? ''}',
      lastName: '${st['last_name'] ?? ''}',
      photoUrl: st['photo_url']?.toString(),
      record: rec is Map
          ? AttendanceRecordModel.fromJson(Map<String, dynamic>.from(rec))
          : null,
    );
  }
}
