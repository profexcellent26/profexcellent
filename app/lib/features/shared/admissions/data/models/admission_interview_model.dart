import 'package:flutter/foundation.dart';

@immutable
class AdmissionInterviewModel {
  const AdmissionInterviewModel({
    required this.id,
    required this.admissionId,
    required this.scheduledDate,
    required this.scheduledTime,
    this.interviewerId,
    this.interviewerName,
    this.location,
    this.notes,
    required this.result,
    this.resultNotes,
    this.createdAt,
  });

  final String id;
  final String admissionId;
  final DateTime scheduledDate;
  final String scheduledTime;
  final String? interviewerId;
  final String? interviewerName;
  final String? location;
  final String? notes;
  final String result; // pending | passed | failed
  final String? resultNotes;
  final DateTime? createdAt;

  factory AdmissionInterviewModel.fromJson(Map<String, dynamic> json) {
    return AdmissionInterviewModel(
      id: '${json['id'] ?? ''}',
      admissionId: '${json['admission_id'] ?? ''}',
      scheduledDate:
          DateTime.tryParse('${json['scheduled_date'] ?? ''}') ??
              DateTime.now(),
      scheduledTime: '${json['scheduled_time'] ?? ''}',
      interviewerId: json['interviewer_id']?.toString(),
      interviewerName: json['interviewer_name']?.toString(),
      location: json['location']?.toString(),
      notes: json['notes']?.toString(),
      result: '${json['result'] ?? 'pending'}',
      resultNotes: json['result_notes']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
