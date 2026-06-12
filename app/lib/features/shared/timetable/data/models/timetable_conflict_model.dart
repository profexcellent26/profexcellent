import 'package:flutter/foundation.dart';

/// Server-side validation conflict (teacher / room / class busy).
@immutable
class TimetableConflictModel {
  const TimetableConflictModel({
    required this.type,
    this.slotId,
    this.detail,
  });

  final String type;
  final String? slotId;
  final String? detail;

  factory TimetableConflictModel.fromJson(Map<String, dynamic> json) {
    return TimetableConflictModel(
      type: '${json['type'] ?? json['code'] ?? 'unknown'}',
      slotId: json['slot_id']?.toString(),
      detail: json['detail']?.toString() ?? json['message']?.toString(),
    );
  }
}
