import 'package:flutter/foundation.dart';

@immutable
class AdmissionDocumentModel {
  const AdmissionDocumentModel({
    required this.id,
    required this.admissionId,
    required this.schoolId,
    required this.documentType,
    required this.fileName,
    required this.fileUrl,
    this.uploadedAt,
  });

  final String id;
  final String admissionId;
  final String schoolId;
  final String documentType;
  final String fileName;
  final String fileUrl;
  final DateTime? uploadedAt;

  factory AdmissionDocumentModel.fromJson(Map<String, dynamic> json) {
    return AdmissionDocumentModel(
      id: '${json['id'] ?? ''}',
      admissionId: '${json['admission_id'] ?? ''}',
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
