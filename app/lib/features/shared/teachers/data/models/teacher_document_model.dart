import 'package:flutter/foundation.dart';

@immutable
class TeacherDocumentModel {
  const TeacherDocumentModel({
    required this.id,
    required this.teacherId,
    required this.documentType,
    required this.fileName,
    required this.fileUrl,
    required this.uploadedAt,
  });

  final String id;
  final String teacherId;
  final String documentType;
  final String fileName;
  final String fileUrl;
  final DateTime uploadedAt;

  factory TeacherDocumentModel.fromJson(Map<String, dynamic> json) {
    return TeacherDocumentModel(
      id: '${json['id'] ?? ''}',
      teacherId: '${json['teacher_id'] ?? ''}',
      documentType: '${json['document_type'] ?? 'other'}',
      fileName: '${json['file_name'] ?? ''}',
      fileUrl: '${json['file_url'] ?? ''}',
      uploadedAt:
          DateTime.tryParse('${json['uploaded_at'] ?? ''}') ?? DateTime.now(),
    );
  }
}
