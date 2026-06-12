import 'package:flutter/foundation.dart';

@immutable
class LeaveTypeModel {
  const LeaveTypeModel({
    required this.id,
    required this.schoolId,
    required this.name,
    required this.daysPerYear,
    this.carryForward = false,
    this.requiresApproval = true,
    this.colorHex = '#4F46E5',
  });

  final String id;
  final String schoolId;
  final String name;
  final int daysPerYear;
  final bool carryForward;
  final bool requiresApproval;
  final String colorHex;

  factory LeaveTypeModel.fromJson(Map<String, dynamic> json) {
    return LeaveTypeModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      daysPerYear: int.tryParse('${json['days_per_year'] ?? 0}') ?? 0,
      carryForward: json['carry_forward'] == true || json['carry_forward'] == 1,
      requiresApproval:
          json['requires_approval'] != false && json['requires_approval'] != 0,
      colorHex: '${json['color_hex'] ?? '#4F46E5'}',
    );
  }
}
