import 'package:flutter/foundation.dart';

@immutable
class AdmissionDecisionModel {
  const AdmissionDecisionModel({
    required this.id,
    required this.admissionId,
    required this.decision,
    this.decidedBy,
    this.decisionReason,
    required this.decisionDate,
    this.assignedClassId,
    this.assignedClassName,
    this.letterSent = false,
    this.enrolled = false,
    this.enrolledAt,
  });

  final String id;
  final String admissionId;
  final String decision; // accepted | rejected | waitlisted
  final String? decidedBy;
  final String? decisionReason;
  final DateTime decisionDate;
  final String? assignedClassId;
  final String? assignedClassName;
  final bool letterSent;
  final bool enrolled;
  final DateTime? enrolledAt;

  factory AdmissionDecisionModel.fromJson(Map<String, dynamic> json) {
    return AdmissionDecisionModel(
      id: '${json['id'] ?? ''}',
      admissionId: '${json['admission_id'] ?? ''}',
      decision: '${json['decision'] ?? 'accepted'}',
      decidedBy: json['decided_by']?.toString(),
      decisionReason: json['decision_reason']?.toString(),
      decisionDate: json['decision_date'] != null
          ? DateTime.tryParse(json['decision_date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      assignedClassId: json['assigned_class_id']?.toString(),
      assignedClassName: json['assigned_class_name']?.toString(),
      letterSent:
          json['letter_sent'] == true || json['letter_sent'] == 1,
      enrolled: json['enrolled'] == true || json['enrolled'] == 1,
      enrolledAt: json['enrolled_at'] != null
          ? DateTime.tryParse(json['enrolled_at'].toString())
          : null,
    );
  }
}

@immutable
class AdmissionStats {
  const AdmissionStats({
    this.totalApplications = 0,
    this.underReview = 0,
    this.interviewsScheduled = 0,
    this.accepted = 0,
    this.rejected = 0,
    this.enrolled = 0,
    this.waitlisted = 0,
  });

  final int totalApplications;
  final int underReview;
  final int interviewsScheduled;
  final int accepted;
  final int rejected;
  final int enrolled;
  final int waitlisted;

  factory AdmissionStats.fromJson(Map<String, dynamic> json) {
    return AdmissionStats(
      totalApplications:
          int.tryParse('${json['total_applications'] ?? 0}') ?? 0,
      underReview: int.tryParse('${json['under_review'] ?? 0}') ?? 0,
      interviewsScheduled:
          int.tryParse('${json['interviews_scheduled'] ?? 0}') ?? 0,
      accepted: int.tryParse('${json['accepted'] ?? 0}') ?? 0,
      rejected: int.tryParse('${json['rejected'] ?? 0}') ?? 0,
      enrolled: int.tryParse('${json['enrolled'] ?? 0}') ?? 0,
      waitlisted: int.tryParse('${json['waitlisted'] ?? 0}') ?? 0,
    );
  }
}
