import 'package:flutter/foundation.dart';

@immutable
class LeaveBalanceModel {
  const LeaveBalanceModel({
    required this.id,
    required this.leaveTypeId,
    required this.leaveTypeName,
    this.colorHex = '#4F46E5',
    required this.entitledDays,
    required this.usedDays,
    required this.remainingDays,
    required this.academicYear,
  });

  final String id;
  final String leaveTypeId;
  final String leaveTypeName;
  final String colorHex;
  final double entitledDays;
  final double usedDays;
  final double remainingDays;
  final String academicYear;

  double get usageRatio =>
      entitledDays > 0 ? (usedDays / entitledDays).clamp(0, 1) : 0;

  factory LeaveBalanceModel.fromJson(Map<String, dynamic> json) {
    return LeaveBalanceModel(
      id: '${json['id'] ?? ''}',
      leaveTypeId: '${json['leave_type_id'] ?? ''}',
      leaveTypeName: '${json['leave_type_name'] ?? ''}',
      colorHex: '${json['color_hex'] ?? '#4F46E5'}',
      entitledDays:
          double.tryParse('${json['entitled_days'] ?? 0}') ?? 0,
      usedDays: double.tryParse('${json['used_days'] ?? 0}') ?? 0,
      remainingDays:
          double.tryParse('${json['remaining_days'] ?? 0}') ?? 0,
      academicYear: '${json['academic_year'] ?? ''}',
    );
  }
}
