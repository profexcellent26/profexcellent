import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

@immutable
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.channel = 'fcm',
    this.status = 'delivered',
    this.dataJson,
    this.sentAt,
    this.readAt,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String channel;
  final String status;
  final Map<String, dynamic>? dataJson;
  final DateTime? sentAt;
  final DateTime? readAt;
  final DateTime? createdAt;

  bool get isRead => readAt != null || status == 'read';

  IconData get typeIcon => switch (type) {
        'attendance_absent' => Icons.person_off_outlined,
        'exam_result' => Icons.grade_outlined,
        'fee_due' || 'fee_overdue' => Icons.receipt_long_outlined,
        'new_message' => Icons.chat_bubble_outline,
        'announcement' => Icons.campaign_outlined,
        'leave_approved' => Icons.check_circle_outline,
        'leave_rejected' => Icons.cancel_outlined,
        'admission_update' => Icons.assignment_ind_outlined,
        'report_card' => Icons.description_outlined,
        _ => Icons.notifications_outlined,
      };

  Color get typeColor => switch (type) {
        'attendance_absent' => AppColors.error,
        'exam_result' => AppColors.primary,
        'fee_due' => Colors.orange,
        'fee_overdue' => AppColors.error,
        'new_message' => AppColors.secondary,
        'announcement' => Colors.amber.shade700,
        'leave_approved' => AppColors.success,
        'leave_rejected' => AppColors.error,
        'admission_update' => AppColors.primary,
        'report_card' => Colors.teal,
        _ => Colors.grey,
      };

  String get navigatePath => switch (type) {
        'attendance_absent' => '/teacher/attendance',
        'exam_result' => '/student/grades',
        'fee_due' || 'fee_overdue' => '/parent/fees',
        'new_message' =>
          '/chat/${dataJson?['chat_id'] ?? ''}',
        'announcement' => '/announcements',
        'report_card' => '/student/report-card',
        'admission_update' => '/school-admin/admissions',
        'leave_approved' || 'leave_rejected' =>
          '/teacher/leave',
        _ => '/',
      };

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? data;
    if (json['data_json'] != null) {
      if (json['data_json'] is Map) {
        data =
            Map<String, dynamic>.from(json['data_json'] as Map);
      } else if (json['data_json'] is String) {
        try {
          data = Map<String, dynamic>.from(
              jsonDecode(json['data_json'] as String) as Map);
        } catch (_) {}
      }
    }

    return NotificationModel(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      body: '${json['body'] ?? ''}',
      type: '${json['type'] ?? 'announcement'}',
      channel: '${json['channel'] ?? 'fcm'}',
      status: '${json['status'] ?? 'delivered'}',
      dataJson: data,
      sentAt: _parseDate(json['sent_at']),
      readAt: _parseDate(json['read_at']),
      createdAt: _parseDate(json['created_at']),
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse('$v');
  }
}
