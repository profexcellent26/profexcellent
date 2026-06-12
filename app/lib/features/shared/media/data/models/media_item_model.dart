import 'package:flutter/foundation.dart';

enum MediaItemType { video, pdf, audio, link }

@immutable
class MediaItemModel {
  const MediaItemModel({
    required this.id,
    required this.lessonId,
    required this.title,
    required this.url,
    required this.type,
    this.thumbnailUrl,
    this.durationSeconds,
    this.description,
    this.isOfflineCached = false,
    this.createdAt,
  });

  final String id;
  final String lessonId;
  final String title;
  final String url;
  final MediaItemType type;
  final String? thumbnailUrl;
  final int? durationSeconds;
  final String? description;
  final bool isOfflineCached;
  final DateTime? createdAt;

  String get durationLabel {
    if (durationSeconds == null) return '';
    final m = durationSeconds! ~/ 60;
    final s = durationSeconds! % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  factory MediaItemModel.fromJson(Map<String, dynamic> json) {
    MediaItemType type;
    switch (json['type']?.toString()) {
      case 'video':
        type = MediaItemType.video;
        break;
      case 'pdf':
        type = MediaItemType.pdf;
        break;
      case 'audio':
        type = MediaItemType.audio;
        break;
      default:
        type = MediaItemType.link;
    }
    return MediaItemModel(
      id: json['id']?.toString() ?? '',
      lessonId: json['lesson_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      url: json['url']?.toString() ?? '',
      type: type,
      thumbnailUrl: json['thumbnail_url']?.toString(),
      durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
      description: json['description']?.toString(),
      isOfflineCached: json['is_offline_cached'] as bool? ?? false,
      createdAt: _parseDate(json['created_at']),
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

  MediaItemModel copyWith({bool? isOfflineCached}) {
    return MediaItemModel(
      id: id,
      lessonId: lessonId,
      title: title,
      url: url,
      type: type,
      thumbnailUrl: thumbnailUrl,
      durationSeconds: durationSeconds,
      description: description,
      isOfflineCached: isOfflineCached ?? this.isOfflineCached,
      createdAt: createdAt,
    );
  }
}
