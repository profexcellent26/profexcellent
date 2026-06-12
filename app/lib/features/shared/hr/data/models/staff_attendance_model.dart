import 'package:flutter/foundation.dart';

@immutable
class StaffAttendanceModel {
  const StaffAttendanceModel({
    required this.id,
    required this.schoolId,
    required this.employeeId,
    required this.employeeType,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.markedBy,
    this.notes,
    this.employeeName,
    this.jobTitle,
    this.department,
  });

  final String id;
  final String schoolId;
  final String employeeId;
  final String employeeType;
  final DateTime date;
  final String? checkInTime;
  final String? checkOutTime;
  final String status;
  final String? markedBy;
  final String? notes;
  final String? employeeName;
  final String? jobTitle;
  final String? department;

  factory StaffAttendanceModel.fromJson(Map<String, dynamic> json) {
    return StaffAttendanceModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      employeeType: '${json['employee_type'] ?? 'staff'}',
      date: _parseDate(json['date']) ?? DateTime.now(),
      checkInTime: json['check_in_time']?.toString(),
      checkOutTime: json['check_out_time']?.toString(),
      status: '${json['status'] ?? 'present'}',
      markedBy: json['marked_by']?.toString(),
      notes: json['notes']?.toString(),
      employeeName: json['employee_name']?.toString(),
      jobTitle: json['job_title']?.toString(),
      department: json['department']?.toString(),
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}

@immutable
class AttendanceSummary {
  const AttendanceSummary({
    this.present = 0,
    this.absent = 0,
    this.late = 0,
    this.onLeave = 0,
    this.halfDay = 0,
  });

  final int present;
  final int absent;
  final int late;
  final int onLeave;
  final int halfDay;

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      present: int.tryParse('${json['present'] ?? 0}') ?? 0,
      absent: int.tryParse('${json['absent'] ?? 0}') ?? 0,
      late: int.tryParse('${json['late'] ?? 0}') ?? 0,
      onLeave: int.tryParse('${json['on_leave'] ?? 0}') ?? 0,
      halfDay: int.tryParse('${json['half_day'] ?? 0}') ?? 0,
    );
  }
}
