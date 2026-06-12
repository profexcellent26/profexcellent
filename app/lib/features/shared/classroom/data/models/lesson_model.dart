import 'package:flutter/foundation.dart';

@immutable
class LessonModel {
  const LessonModel({
    required this.id,
    required this.schoolId,
    required this.classId,
    required this.subjectId,
    required this.title,
    this.description,
    this.teacherId,
    this.teacherName,
    this.className,
    this.subjectName,
    this.pdfUrl,
    this.videoUrl,
    this.createdAt,
    this.updatedAt,
    this.filesCount = 0,
    this.annotationsCount = 0,
  });

  final String id;
  final String schoolId;
  final String classId;
  final String subjectId;
  final String title;
  final String? description;
  final String? teacherId;
  final String? teacherName;
  final String? className;
  final String? subjectName;
  final String? pdfUrl;
  final String? videoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int filesCount;
  final int annotationsCount;

  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      id: json['id']?.toString() ?? '',
      schoolId: json['school_id']?.toString() ?? '',
      classId: json['class_id']?.toString() ?? '',
      subjectId: json['subject_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      teacherId: json['teacher_id']?.toString(),
      teacherName: json['teacher_name']?.toString(),
      className: json['class_name']?.toString(),
      subjectName: json['subject_name']?.toString(),
      pdfUrl: json['pdf_url']?.toString(),
      videoUrl: json['video_url']?.toString(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      filesCount: (json['files_count'] as num?)?.toInt() ?? 0,
      annotationsCount: (json['annotations_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'school_id': schoolId,
        'class_id': classId,
        'subject_id': subjectId,
        'title': title,
        'description': description,
        'teacher_id': teacherId,
        'pdf_url': pdfUrl,
        'video_url': videoUrl,
      };

  LessonModel copyWith({
    String? title,
    String? description,
    String? pdfUrl,
    String? videoUrl,
  }) {
    return LessonModel(
      id: id,
      schoolId: schoolId,
      classId: classId,
      subjectId: subjectId,
      title: title ?? this.title,
      description: description ?? this.description,
      teacherId: teacherId,
      teacherName: teacherName,
      className: className,
      subjectName: subjectName,
      pdfUrl: pdfUrl ?? this.pdfUrl,
      videoUrl: videoUrl ?? this.videoUrl,
      createdAt: createdAt,
      updatedAt: updatedAt,
      filesCount: filesCount,
      annotationsCount: annotationsCount,
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return null;
    }
  }
}
