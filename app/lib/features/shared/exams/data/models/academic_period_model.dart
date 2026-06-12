import 'package:flutter/foundation.dart';

@immutable
class AcademicPeriodModel {
  const AcademicPeriodModel({
    required this.id,
    required this.name,
    required this.type,
    required this.startDate,
    required this.endDate,
    required this.academicYear,
    this.isActive = false,
  });

  final String id;
  final String name;
  final String type;
  final String startDate;
  final String endDate;
  final String academicYear;
  final bool isActive;

  factory AcademicPeriodModel.fromJson(Map<String, dynamic> json) {
    return AcademicPeriodModel(
      id: '${json['id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      type: '${json['type'] ?? 'semester'}',
      startDate: '${json['start_date'] ?? ''}',
      endDate: '${json['end_date'] ?? ''}',
      academicYear: '${json['academic_year'] ?? ''}',
      isActive: json['is_active'] == true || json['is_active'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'type': type,
        'start_date': startDate,
        'end_date': endDate,
        'academic_year': academicYear,
        'is_active': isActive,
      };
}
