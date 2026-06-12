import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:math_expressions/math_expressions.dart';

import 'whiteboard_elements.dart';

/// Renders up to four curves with axes + grid inside [rect] (local coords).
class GraphPlotPainter extends CustomPainter {
  GraphPlotPainter({
    required this.xMin,
    required this.xMax,
    required this.autoY,
    this.yMin,
    this.yMax,
    required this.functions,
    required this.axisColor,
    required this.gridColor,
    required this.textColor,
  });

  final double xMin;
  final double xMax;
  final bool autoY;
  final double? yMin;
  final double? yMax;
  final List<GraphFunctionSpec> functions;
  final Color axisColor;
  final Color gridColor;
  final Color textColor;

  static String normalizeExpr(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return '0';
    s = s.replaceAll('×', '*').replaceAll('÷', '/').replaceAll(',', '.');
    return s;
  }

  static double? _sample(Expression exp, ContextModel cm, Variable xv, double x) {
    try {
      cm.bindVariable(xv, Number(x));
      final Object? v = exp.evaluate(EvaluationType.REAL, cm);
      if (v is double && v.isFinite) return v;
      if (v is num && v.isFinite) return v.toDouble();
    } catch (_) {}
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = Colors.white.withValues(alpha: 0.92);
    canvas.drawRect(Offset.zero & size, bg);

    final pad = 28.0;
    final inner = Rect.fromLTWH(pad, pad, size.width - 2 * pad, size.height - 2 * pad);
    if (inner.width <= 4 || inner.height <= 4) return;

    final xv = Variable('x');
    final parsersOk = <Expression?>[];
    for (final f in functions.take(4)) {
      try {
        parsersOk.add(Parser().parse(normalizeExpr(f.expression)));
      } catch (_) {
        parsersOk.add(null);
      }
    }

    const samples = 280;
    double ymin = yMin ?? double.infinity;
    double ymax = yMax ?? double.negativeInfinity;

    if (autoY || yMin == null || yMax == null) {
      ymin = double.infinity;
      ymax = double.negativeInfinity;
      for (final exp in parsersOk) {
        if (exp == null) continue;
        final cm = ContextModel();
        for (var i = 0; i <= samples; i++) {
          final t = i / samples;
          final x = xMin + (xMax - xMin) * t;
          final y = _sample(exp, cm, xv, x);
          if (y != null) {
            ymin = math.min(ymin, y);
            ymax = math.max(ymax, y);
          }
        }
      }
      if (!ymin.isFinite || !ymax.isFinite || (ymax - ymin).abs() < 1e-6) {
        ymin = -1;
        ymax = 1;
      } else {
        final padY = (ymax - ymin) * 0.08 + 0.5;
        ymin -= padY;
        ymax += padY;
      }
    } else {
      ymin = yMin!;
      ymax = yMax!;
      if ((ymax - ymin).abs() < 1e-9) {
        ymax = ymin + 1;
      }
    }

    double sx(double x) => inner.left + (x - xMin) / (xMax - xMin) * inner.width;
    double sy(double y) => inner.bottom - (y - ymin) / (ymax - ymin) * inner.height;

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = gridColor;
    const gx = 10;
    for (var i = 0; i <= gx; i++) {
      final xx = inner.left + inner.width * i / gx;
      canvas.drawLine(Offset(xx, inner.top), Offset(xx, inner.bottom), gridPaint);
    }
    const gy = 8;
    for (var i = 0; i <= gy; i++) {
      final yy = inner.top + inner.height * i / gy;
      canvas.drawLine(Offset(inner.left, yy), Offset(inner.right, yy), gridPaint);
    }

    final axisPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = axisColor;

    final xAxisY = sy(0).clamp(inner.top, inner.bottom);
    if (0 >= ymin && 0 <= ymax) {
      canvas.drawLine(Offset(inner.left, xAxisY), Offset(inner.right, xAxisY), axisPaint);
    }

    final yAxisX = sx(0).clamp(inner.left, inner.right);
    if (0 >= xMin && 0 <= xMax) {
      canvas.drawLine(Offset(yAxisX, inner.top), Offset(yAxisX, inner.bottom), axisPaint);
    }

    canvas.drawRect(inner, axisPaint);

    for (var fi = 0; fi < parsersOk.length; fi++) {
      final exp = parsersOk[fi];
      if (exp == null) continue;
      final color = functions[fi].color;
      final curve = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color;
      final path = Path();
      var moved = false;
      final cm = ContextModel();
      for (var i = 0; i <= samples; i++) {
        final t = i / samples;
        final x = xMin + (xMax - xMin) * t;
        final y = _sample(exp, cm, xv, x);
        if (y == null) {
          moved = false;
          continue;
        }
        final px = sx(x);
        final py = sy(y);
        if (!px.isFinite || !py.isFinite) {
          moved = false;
          continue;
        }
        if (!moved) {
          path.moveTo(px, py);
          moved = true;
        } else {
          path.lineTo(px, py);
        }
      }
      canvas.drawPath(path, curve);
    }

    final tp = TextPainter(textDirection: TextDirection.ltr);
    tp.text = TextSpan(text: 'x:${xMin.toStringAsFixed(1)}→${xMax.toStringAsFixed(1)}', style: TextStyle(fontSize: 10, color: textColor));
    tp.layout();
    tp.paint(canvas, Offset(pad, 4));

    tp.text = TextSpan(text: 'y:${ymin.toStringAsFixed(1)}→${ymax.toStringAsFixed(1)}', style: TextStyle(fontSize: 10, color: textColor));
    tp.layout();
    tp.paint(canvas, Offset(inner.right - tp.width, inner.bottom + 4));
  }

  @override
  bool shouldRepaint(covariant GraphPlotPainter oldDelegate) =>
      oldDelegate.xMin != xMin ||
      oldDelegate.xMax != xMax ||
      oldDelegate.functions != functions;
}
