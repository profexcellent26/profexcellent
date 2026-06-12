import 'dart:ui';

import 'package:flutter/material.dart';

/// Serializable stroke aligned with teacher WS `whiteboard_stroke` payloads (freehand).
class LiveBoardStroke {
  const LiveBoardStroke({
    required this.points,
    required this.color,
    required this.width,
    this.isEraser = false,
  });

  final List<Offset> points;
  final Color color;
  final double width;
  final bool isEraser;

  static LiveBoardStroke? tryParse(Map<String, dynamic> raw) {
    final type = '${raw['type'] ?? ''}';
    if (type != 'freehand') return null;
    final ptsIn = raw['points'];
    if (ptsIn is! List || ptsIn.isEmpty) return null;
    final pts = <Offset>[];
    for (final p in ptsIn) {
      if (p is Map) {
        final dx = (p['dx'] as num?)?.toDouble() ?? (p['x'] as num?)?.toDouble();
        final dy = (p['dy'] as num?)?.toDouble() ?? (p['y'] as num?)?.toDouble();
        if (dx != null && dy != null) {
          pts.add(Offset(dx, dy));
        }
      }
    }
    if (pts.isEmpty) return null;
    final colorVal = raw['color'];
    Color color = const Color(0xFF000000);
    if (colorVal is int) {
      color = Color(colorVal);
    } else if (colorVal is num) {
      color = Color(colorVal.toInt());
    }
    final w = (raw['width'] as num?)?.toDouble() ??
        (raw['stroke_width'] as num?)?.toDouble() ??
        3.0;
    final eraser = raw['isEraser'] == true ||
        raw['eraser'] == true ||
        raw['tool'] == 'eraser';

    return LiveBoardStroke(
      points: pts,
      color: color,
      width: w.clamp(1, 48),
      isEraser: eraser,
    );
  }
}

/// Same drawing logic as teacher `_WhiteboardPainter` (freehand segments).
class LiveWhiteboardPainter extends CustomPainter {
  const LiveWhiteboardPainter({required this.strokes});

  final List<LiveBoardStroke> strokes;

  void _paintStrokes(Canvas canvas, List<LiveBoardStroke> list) {
    for (final stroke in list) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..blendMode = stroke.isEraser ? BlendMode.clear : BlendMode.srcOver;
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first, stroke.width / 2, paint);
        continue;
      }
      final path = Path()..moveTo(stroke.points[0].dx, stroke.points[0].dy);
      for (var i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _paintStrokes(canvas, strokes);
  }

  @override
  bool shouldRepaint(covariant LiveWhiteboardPainter oldDelegate) {
    return oldDelegate.strokes.length != strokes.length;
  }
}
