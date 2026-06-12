import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class LiveCourseModel {
  LiveCourseModel({
    required this.raw,
  });

  final Map<String, dynamic> raw;

  int get id => (raw['id'] as num).toInt();
  String get title => '${raw['title'] ?? ''}';
  String get description => '${raw['description'] ?? ''}';
  String get teacherName => '${raw['teacher_name'] ?? ''}'.trim();
  String? get teacherAvatar =>
      raw['teacher_avatar'] != null ? '${raw['teacher_avatar']}' : null;
  String get niveauNom => '${raw['niveau_nom'] ?? ''}';
  String get matiereNom => '${raw['matiere_nom'] ?? ''}';
  DateTime? get startDate => DateTime.tryParse('${raw['start_date'] ?? ''}');
  DateTime? get endDate => DateTime.tryParse('${raw['end_date'] ?? ''}');
  String get streamKey => '${raw['stream_key'] ?? raw['channel_name'] ?? ''}';
  String get playbackUrl => '${raw['playback_url'] ?? ''}';
  String get rtmpUrl => '${raw['rtmp_url'] ?? 'rtmp://yourdomain.com/live'}';
  String? get thumbnailUrl =>
      raw['thumbnail_url'] != null ? '${raw['thumbnail_url']}' : null;
  String get status {
    final s = '${raw['status'] ?? 'OFFLINE'}'.toLowerCase();
    return s == 'live' ? 'LIVE' : 'OFFLINE';
  }

  int get enrolledCount => (raw['enrolled_count'] as num?)?.toInt() ?? 0;
  int get maxParticipants => (raw['max_participants'] as num?)?.toInt() ?? 100;

  bool get isLive => status == 'LIVE';
  bool get isOffline => status == 'OFFLINE';

  Color get statusColor {
    switch (status) {
      case 'LIVE':
        return const Color(0xFFDC2626);
      case 'OFFLINE':
        return const Color(0xFF6B7280);
      default:
        return const Color(0xFF6B7280);
    }
  }

  String get statusLabelKey {
    switch (status) {
      case 'LIVE':
        return 'live.status.live';
      case 'OFFLINE':
        return 'live.status.offline';
      default:
        return 'live.status.offline';
    }
  }

  String get statusLabel => statusLabelKey.tr();

  Duration get timeUntilStart {
    final s = startDate;
    if (s == null) return Duration.zero;
    return s.difference(DateTime.now());
  }
}
