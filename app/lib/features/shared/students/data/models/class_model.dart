import 'package:flutter/foundation.dart';

@immutable
class ClassModel {
  const ClassModel({
    required this.id,
    required this.schoolId,
    required this.name,
    this.section,
    this.gradeLevel,
    this.academicYear,
    this.teacherId,
    this.capacity,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String name;
  final String? section;
  final String? gradeLevel;
  final String? academicYear;
  final String? teacherId;
  final int? capacity;
  final DateTime? createdAt;

  String get displayName {
    final s = section;
    if (s != null && s.isNotEmpty) return '$name — $s';
    return name;
  }

  factory ClassModel.fromJson(Map<String, dynamic> json) {
    return ClassModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      name: '${json['name'] ?? ''}',
      section: json['section']?.toString(),
      gradeLevel: json['grade_level']?.toString(),
      academicYear: json['academic_year']?.toString(),
      teacherId: json['teacher_id']?.toString(),
      capacity: json['capacity'] is int
          ? json['capacity'] as int
          : int.tryParse('${json['capacity'] ?? ''}'),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
