import 'package:flutter/foundation.dart';

@immutable
class StudentDocumentModel {
  const StudentDocumentModel({
    required this.id,
    required this.studentId,
    required this.schoolId,
    required this.documentType,
    required this.fileName,
    required this.fileUrl,
    this.uploadedAt,
  });

  final String id;
  final String studentId;
  final String schoolId;
  final String documentType;
  final String fileName;
  final String fileUrl;
  final DateTime? uploadedAt;

  factory StudentDocumentModel.fromJson(Map<String, dynamic> json) {
    return StudentDocumentModel(
      id: '${json['id'] ?? ''}',
      studentId: '${json['student_id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      documentType: '${json['document_type'] ?? 'other'}',
      fileName: '${json['file_name'] ?? ''}',
      fileUrl: '${json['file_url'] ?? ''}',
      uploadedAt: json['uploaded_at'] != null
          ? DateTime.tryParse(json['uploaded_at'].toString())
          : null,
    );
  }
}
