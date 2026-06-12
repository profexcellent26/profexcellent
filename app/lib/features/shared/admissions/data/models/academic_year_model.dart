import 'package:flutter/foundation.dart';

@immutable
class AcademicYearModel {
  const AcademicYearModel({
    required this.id,
    required this.schoolId,
    required this.name,
    required this.startDate,
    required this.endDate,
    this.isCurrent = false,
    this.enrollmentOpen = false,
    this.maxCapacity,
    this.totalApplications = 0,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final bool isCurrent;
  final bool enrollmentOpen;
  final int? maxCapacity;
  final int totalApplications;
  final DateTime? createdAt;

  factory AcademicYearModel.fromJson(Map<String, dynamic> json) {
    return AcademicYearModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      startDate:
          DateTime.tryParse('${json['start_date'] ?? ''}') ?? DateTime.now(),
      endDate:
          DateTime.tryParse('${json['end_date'] ?? ''}') ?? DateTime.now(),
      isCurrent:
          json['is_current'] == true || json['is_current'] == 1,
      enrollmentOpen:
          json['enrollment_open'] == true || json['enrollment_open'] == 1,
      maxCapacity:
          json['max_capacity'] != null
              ? int.tryParse('${json['max_capacity']}')
              : null,
      totalApplications:
          int.tryParse('${json['total_applications'] ?? 0}') ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'start_date': startDate.toIso8601String().substring(0, 10),
        'end_date': endDate.toIso8601String().substring(0, 10),
        'enrollment_open': enrollmentOpen,
        if (maxCapacity != null) 'max_capacity': maxCapacity,
      };
}
