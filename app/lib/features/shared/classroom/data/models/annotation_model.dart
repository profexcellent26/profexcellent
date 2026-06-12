import 'dart:ui';
import 'package:flutter/foundation.dart';

/// A single drawn stroke on the annotation canvas.
@immutable
class AnnotationStroke {
  const AnnotationStroke({
    required this.points,
    required this.color,
    required this.strokeWidth,
    this.isEraser = false,
  });

  final List<Offset> points;
  final Color color;
  final double strokeWidth;
  final bool isEraser;

  Map<String, dynamic> toJson() => {
        'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
        'color': color.value,
        'stroke_width': strokeWidth,
        'is_eraser': isEraser,
      };

  factory AnnotationStroke.fromJson(Map<String, dynamic> json) {
    final pts = (json['points'] as List<dynamic>?)
            ?.map((p) => Offset(
                  (p['x'] as num).toDouble(),
                  (p['y'] as num).toDouble(),
                ))
            .toList() ??
        [];
    return AnnotationStroke(
      points: pts,
      color: Color(json['color'] as int? ?? 0xFF000000),
      strokeWidth: (json['stroke_width'] as num?)?.toDouble() ?? 3.0,
      isEraser: json['is_eraser'] as bool? ?? false,
    );
  }
}

/// Persisted set of strokes for one lesson + page.
@immutable
class AnnotationModel {
  const AnnotationModel({
    required this.id,
    required this.lessonId,
    required this.page,
    required this.strokes,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String lessonId;
  final int page;
  final List<AnnotationStroke> strokes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory AnnotationModel.fromJson(Map<String, dynamic> json) {
    final rawStrokes = json['strokes'] as List<dynamic>? ?? [];
    return AnnotationModel(
      id: json['id']?.toString() ?? '',
      lessonId: json['lesson_id']?.toString() ?? '',
      page: (json['page'] as num?)?.toInt() ?? 1,
      strokes: rawStrokes
          .map((s) => AnnotationStroke.fromJson(s as Map<String, dynamic>))
          .toList(),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() => {
        'lesson_id': lessonId,
        'page': page,
        'strokes': strokes.map((s) => s.toJson()).toList(),
      };

  static DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    try {
      return DateTime.parse(v.toString());
    } catch (_) {
      return null;
    }
  }
}
