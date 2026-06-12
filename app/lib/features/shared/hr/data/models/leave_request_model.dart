import 'package:flutter/foundation.dart';

@immutable
class LeaveRequestModel {
  const LeaveRequestModel({
    required this.id,
    required this.schoolId,
    required this.employeeId,
    required this.employeeType,
    required this.leaveTypeId,
    this.leaveTypeName,
    this.leaveTypeColor,
    required this.startDate,
    required this.endDate,
    required this.totalDays,
    this.reason,
    this.supportingDocUrl,
    required this.status,
    this.reviewNote,
    this.employeeName,
    required this.createdAt,
  });

  final String id;
  final String schoolId;
  final String employeeId;
  final String employeeType;
  final String leaveTypeId;
  final String? leaveTypeName;
  final String? leaveTypeColor;
  final DateTime startDate;
  final DateTime endDate;
  final double totalDays;
  final String? reason;
  final String? supportingDocUrl;
  final String status;
  final String? reviewNote;
  final String? employeeName;
  final DateTime createdAt;

  factory LeaveRequestModel.fromJson(Map<String, dynamic> json) {
    return LeaveRequestModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      employeeId: '${json['employee_id'] ?? ''}',
      employeeType: '${json['employee_type'] ?? 'staff'}',
      leaveTypeId: '${json['leave_type_id'] ?? ''}',
      leaveTypeName: json['leave_type_name']?.toString(),
      leaveTypeColor: json['leave_type_color']?.toString(),
      startDate: _parseDate(json['start_date']) ?? DateTime.now(),
      endDate: _parseDate(json['end_date']) ?? DateTime.now(),
      totalDays: double.tryParse('${json['total_days'] ?? 1}') ?? 1,
      reason: json['reason']?.toString(),
      supportingDocUrl: json['supporting_doc_url']?.toString(),
      status: '${json['status'] ?? 'pending'}',
      reviewNote: json['review_note']?.toString(),
      employeeName: json['employee_name']?.toString(),
      createdAt: _parseDate(json['created_at']) ?? DateTime.now(),
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    if (v is DateTime) return v;
    return DateTime.tryParse(v.toString());
  }
}
