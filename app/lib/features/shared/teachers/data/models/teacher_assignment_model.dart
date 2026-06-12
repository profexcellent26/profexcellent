import 'package:flutter/foundation.dart';

@immutable
class TeacherAssignmentModel {
  const TeacherAssignmentModel({
    required this.id,
    required this.teacherId,
    required this.subjectId,
    required this.subjectName,
    this.subjectColor = '#4F46E5',
    required this.classId,
    required this.className,
    this.studentsCount = 0,
    required this.academicYear,
    this.isPrimary = true,
  });

  final String id;
  final String teacherId;
  final String subjectId;
  final String subjectName;
  final String subjectColor;
  final String classId;
  final String className;
  final int studentsCount;
  final String academicYear;
  final bool isPrimary;

  factory TeacherAssignmentModel.fromJson(Map<String, dynamic> json) {
    return TeacherAssignmentModel(
      id: '${json['id'] ?? ''}',
      teacherId: '${json['teacher_id'] ?? ''}',
      subjectId: '${json['subject_id'] ?? ''}',
      subjectName: '${json['subject_name'] ?? ''}',
      subjectColor: '${json['subject_color'] ?? '#4F46E5'}',
      classId: '${json['class_id'] ?? ''}',
      className: '${json['class_name'] ?? ''}',
      studentsCount: int.tryParse('${json['students_count'] ?? 0}') ?? 0,
      academicYear: '${json['academic_year'] ?? ''}',
      isPrimary: json['is_primary'] == true || json['is_primary'] == 1,
    );
  }
}
