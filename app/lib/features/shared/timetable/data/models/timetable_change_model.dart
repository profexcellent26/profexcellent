import 'package:flutter/foundation.dart';

@immutable
class TimetableChangeModel {
  const TimetableChangeModel({
    required this.id,
    required this.schoolId,
    required this.slotId,
    required this.changeDate,
    this.originalTeacherId,
    this.substituteTeacherId,
    this.reason,
    this.notified = false,
    this.createdAt,
  });

  final String id;
  final String schoolId;
  final String slotId;
  final DateTime changeDate;
  final String? originalTeacherId;
  final String? substituteTeacherId;
  final String? reason;
  final bool notified;
  final DateTime? createdAt;

  factory TimetableChangeModel.fromJson(Map<String, dynamic> json) {
    return TimetableChangeModel(
      id: '${json['id'] ?? ''}',
      schoolId: '${json['school_id'] ?? ''}',
      slotId: '${json['slot_id'] ?? ''}',
      changeDate: DateTime.tryParse('${json['change_date'] ?? ''}') ??
          DateTime.now(),
      originalTeacherId: json['original_teacher_id']?.toString(),
      substituteTeacherId: json['substitute_teacher_id']?.toString(),
      reason: json['reason']?.toString(),
      notified: json['notified'] == true || json['notified'] == 1,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
