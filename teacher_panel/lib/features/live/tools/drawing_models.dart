import 'dart:convert';

import 'package:flutter/material.dart';

/// Serializable stroke for whiteboard sync (WebSocket JSON).
sealed class DrawingStroke {
  const DrawingStroke();

  Map<String, dynamic> toJson();
}

/// Freehand pen or highlighter.
class FreehandStroke extends DrawingStroke {
  FreehandStroke({
    required this.points,
    required this.color,
    required this.width,
    this.highlighter = false,
    this.opacity = 1.0,
  });

  final List<Offset> points;
  final Color color;
  final double width;
  final bool highlighter;

  /// Stroke opacity (highlighter uses slider 0.2–1.0 multiplied into paint alpha).
  final double opacity;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'freehand',
        'highlighter': highlighter,
        'color': _colorToHex(color),
        'width': width,
        if (opacity != 1.0) 'opacity': opacity,
        'points': points.map((p) => {'x': p.dx, 'y': p.dy}).toList(),
      };

  static FreehandStroke fromJson(Map<String, dynamic> m) {
    final pts = (m['points'] as List<dynamic>? ?? [])
        .map((e) => Offset((e['x'] as num).toDouble(), (e['y'] as num).toDouble()))
        .toList();
    return FreehandStroke(
      points: pts,
      color: _colorFromHex(m['color'] as String? ?? '#000000'),
      width: (m['width'] as num?)?.toDouble() ?? 2,
      highlighter: m['highlighter'] == true,
      opacity: (m['opacity'] as num?)?.toDouble().clamp(0.05, 1.0) ?? 1.0,
    );
  }
}

class LineStroke extends DrawingStroke {
  LineStroke({
    required this.start,
    required this.end,
    required this.color,
    required this.width,
    this.arrow = false,
  });

  final Offset start;
  final Offset end;
  final Color color;
  final double width;
  final bool arrow;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'line',
        'arrow': arrow,
        'color': _colorToHex(color),
        'width': width,
        'sx': start.dx,
        'sy': start.dy,
        'ex': end.dx,
        'ey': end.dy,
      };

  static LineStroke fromJson(Map<String, dynamic> m) => LineStroke(
        start: Offset((m['sx'] as num).toDouble(), (m['sy'] as num).toDouble()),
        end: Offset((m['ex'] as num).toDouble(), (m['ey'] as num).toDouble()),
        color: _colorFromHex(m['color'] as String? ?? '#000000'),
        width: (m['width'] as num?)?.toDouble() ?? 2,
        arrow: m['arrow'] == true,
      );
}

class RectStroke extends DrawingStroke {
  RectStroke({required this.rect, required this.color, required this.width});

  final Rect rect;
  final Color color;
  final double width;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'rect',
        'color': _colorToHex(color),
        'width': width,
        'l': rect.left,
        't': rect.top,
        'r': rect.right,
        'b': rect.bottom,
      };

  static RectStroke fromJson(Map<String, dynamic> m) => RectStroke(
        rect: Rect.fromLTRB(
          (m['l'] as num).toDouble(),
          (m['t'] as num).toDouble(),
          (m['r'] as num).toDouble(),
          (m['b'] as num).toDouble(),
        ),
        color: _colorFromHex(m['color'] as String? ?? '#000000'),
        width: (m['width'] as num?)?.toDouble() ?? 2,
      );
}

class OvalStroke extends DrawingStroke {
  OvalStroke({required this.rect, required this.color, required this.width});

  final Rect rect;
  final Color color;
  final double width;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'oval',
        'color': _colorToHex(color),
        'width': width,
        'l': rect.left,
        't': rect.top,
        'r': rect.right,
        'b': rect.bottom,
      };

  static OvalStroke fromJson(Map<String, dynamic> m) => OvalStroke(
        rect: Rect.fromLTRB(
          (m['l'] as num).toDouble(),
          (m['t'] as num).toDouble(),
          (m['r'] as num).toDouble(),
          (m['b'] as num).toDouble(),
        ),
        color: _colorFromHex(m['color'] as String? ?? '#000000'),
        width: (m['width'] as num?)?.toDouble() ?? 2,
      );
}

class TextStroke extends DrawingStroke {
  TextStroke({required this.offset, required this.text, required this.color, required this.fontSize});

  final Offset offset;
  final String text;
  final Color color;
  final double fontSize;

  @override
  Map<String, dynamic> toJson() => {
        'type': 'text',
        'text': text,
        'color': _colorToHex(color),
        'fontSize': fontSize,
        'x': offset.dx,
        'y': offset.dy,
      };

  static TextStroke fromJson(Map<String, dynamic> m) => TextStroke(
        offset: Offset((m['x'] as num).toDouble(), (m['y'] as num).toDouble()),
        text: m['text'] as String? ?? '',
        color: _colorFromHex(m['color'] as String? ?? '#000000'),
        fontSize: (m['fontSize'] as num?)?.toDouble() ?? 16,
      );
}

DrawingStroke? strokeFromJson(Map<String, dynamic> m) {
  switch (m['type']) {
    case 'freehand':
      return FreehandStroke.fromJson(m);
    case 'line':
      return LineStroke.fromJson(m);
    case 'rect':
      return RectStroke.fromJson(m);
    case 'oval':
      return OvalStroke.fromJson(m);
    case 'text':
      return TextStroke.fromJson(m);
    default:
      return null;
  }
}

List<DrawingStroke> strokesFromJsonString(String raw) {
  final decoded = jsonDecode(raw);
  if (decoded is! List) return [];
  final out = <DrawingStroke>[];
  for (final e in decoded) {
    if (e is Map<String, dynamic>) {
      final s = strokeFromJson(e);
      if (s != null) out.add(s);
    }
  }
  return out;
}

String strokesToJsonString(List<DrawingStroke> strokes) =>
    jsonEncode(strokes.map((s) => s.toJson()).toList());

String _colorToHex(Color c) {
  final a = (c.a * 255).round().clamp(0, 255);
  final r = (c.r * 255).round().clamp(0, 255);
  final g = (c.g * 255).round().clamp(0, 255);
  final b = (c.b * 255).round().clamp(0, 255);
  return '#${a.toRadixString(16).padLeft(2, '0')}'
      '${r.toRadixString(16).padLeft(2, '0')}'
      '${g.toRadixString(16).padLeft(2, '0')}'
      '${b.toRadixString(16).padLeft(2, '0')}';
}

Color _colorFromHex(String hex) {
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  if (h.length != 8) return Colors.black;
  final v = int.tryParse(h, radix: 16);
  if (v == null) return Colors.black;
  return Color(v);
}

/// Paints all strokes on canvas (optionally transparent background).
class WhiteboardPainter extends CustomPainter {
  WhiteboardPainter({
    required this.strokes,
    required this.backgroundColor,
    this.draft,
  });

  final List<DrawingStroke> strokes;
  final Color backgroundColor;
  final DrawingStroke? draft;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = backgroundColor);

    for (final stroke in strokes) {
      _paintStroke(canvas, stroke);
    }
    if (draft != null) {
      _paintStroke(canvas, draft!);
    }
  }

  void _paintStroke(Canvas canvas, DrawingStroke stroke) {
    switch (stroke) {
      case FreehandStroke(:final points, :final color, :final width, :final highlighter, :final opacity):
        if (points.length < 2) return;
        final path = Path()..moveTo(points.first.dx, points.first.dy);
        for (var i = 1; i < points.length; i++) {
          path.lineTo(points[i].dx, points[i].dy);
        }
        final baseAlpha = highlighter ? 0.35 * opacity : opacity;
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = highlighter ? width * 2 : width
          ..color = color.withValues(alpha: baseAlpha.clamp(0.0, 1.0));
        canvas.drawPath(path, paint);
      case LineStroke(:final start, :final end, :final color, :final width, :final arrow):
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color;
        canvas.drawLine(start, end, paint);
        if (arrow) {
          final dir = end - start;
          final len = dir.distance;
          if (len > 8) {
            final u = dir / len;
            final perp = Offset(-u.dy, u.dx);
            final tip = end;
            final wing = 12.0;
            final base = end - u * wing;
            final path = Path()
              ..moveTo(tip.dx, tip.dy)
              ..lineTo(base.dx + perp.dx * 6, base.dy + perp.dy * 6)
              ..lineTo(base.dx - perp.dx * 6, base.dy - perp.dy * 6)
              ..close();
            canvas.drawPath(path, Paint()..color = color);
          }
        }
      case RectStroke(:final rect, :final color, :final width):
        canvas.drawRect(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color,
        );
      case OvalStroke(:final rect, :final color, :final width):
        canvas.drawOval(
          rect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color,
        );
      case TextStroke(:final offset, :final text, :final color, :final fontSize):
        final tp = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(color: color, fontSize: fontSize, height: 1.2),
          ),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 800);
        tp.paint(canvas, offset);
    }
  }

  @override
  bool shouldRepaint(covariant WhiteboardPainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.draft != draft ||
      oldDelegate.backgroundColor != backgroundColor;
}
