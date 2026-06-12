import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

@immutable
class AnnouncementModel {
  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.body,
    this.imageUrl,
    this.targetType = 'all',
    this.targetValue,
    this.priority = 'normal',
    this.status = 'draft',
    this.publishedAt,
    this.expiresAt,
    this.authorName,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String? imageUrl;
  final String targetType; // all | role | class
  final String? targetValue;
  final String priority; // normal | high | urgent
  final String status; // draft | published | archived
  final DateTime? publishedAt;
  final DateTime? expiresAt;
  final String? authorName;
  final DateTime? createdAt;

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);

  Color get priorityColor => switch (priority) {
        'urgent' => AppColors.error,
        'high' => Colors.amber.shade700,
        _ => AppColors.primary,
      };

  factory AnnouncementModel.fromJson(Map<String, dynamic> json) {
    return AnnouncementModel(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? ''}',
      body: '${json['body'] ?? ''}',
      imageUrl: json['image_url']?.toString(),
      targetType: '${json['target_type'] ?? 'all'}',
      targetValue: json['target_value']?.toString(),
      priority: '${json['priority'] ?? 'normal'}',
      status: '${json['status'] ?? 'draft'}',
      publishedAt: _parseDate(json['published_at']),
      expiresAt: _parseDate(json['expires_at']),
      authorName: json['author_name']?.toString(),
      createdAt: _parseDate(json['created_at']),
    );
  }

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse('$v');
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'body': body,
        if (imageUrl != null) 'image_url': imageUrl,
        'target_type': targetType,
        if (targetValue != null) 'target_value': targetValue,
        'priority': priority,
        if (expiresAt != null)
          'expires_at': expiresAt!.toIso8601String(),
      };
}
