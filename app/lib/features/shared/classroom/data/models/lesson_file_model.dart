import 'package:flutter/foundation.dart';

enum LessonFileType { pdf, video, image, other }

@immutable
class LessonFileModel {
  const LessonFileModel({
    required this.id,
    required this.lessonId,
    required this.name,
    required this.url,
    required this.type,
    this.sizeBytes,
    this.uploadedAt,
  });

  final String id;
  final String lessonId;
  final String name;
  final String url;
  final LessonFileType type;
  final int? sizeBytes;
  final DateTime? uploadedAt;

  String get sizeLabel {
    if (sizeBytes == null) return '';
    final kb = sizeBytes! / 1024;
    if (kb < 1024) return '${kb.toStringAsFixed(1)} KB';
    return '${(kb / 1024).toStringAsFixed(1)} MB';
  }

  factory LessonFileModel.fromJson(Map<String, dynamic> json) {
    final ext = (json['name']?.toString() ?? '').split('.').last.toLowerCase();
    LessonFileType type;
    if (['pdf'].contains(ext)) {
      type = LessonFileType.pdf;
    } else if (['mp4', 'mov', 'avi', 'mkv', 'webm'].contains(ext)) {
      type = LessonFileType.video;
    } else if (['jpg', 'jpeg', 'png', 'gif', 'webp'].contains(ext)) {
      type = LessonFileType.image;
    } else {
      type = LessonFileType.other;
    }

    return LessonFileModel(
      id: json['id']?.toString() ?? '',
      lessonId: json['lesson_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      type: type,
      sizeBytes: (json['size_bytes'] as num?)?.toInt(),
      uploadedAt: _parseDate(json['uploaded_at']),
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
