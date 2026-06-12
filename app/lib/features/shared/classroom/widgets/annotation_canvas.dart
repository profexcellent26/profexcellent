import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/shared/classroom/data/models/annotation_model.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';

/// Transparent overlay canvas drawn on top of the PDF viewer.
class AnnotationCanvas extends StatelessWidget {
  const AnnotationCanvas({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ClassroomProvider>();
    final isDrawing = provider.drawTool != DrawTool.none;

    return GestureDetector(
      behavior: isDrawing ? HitTestBehavior.opaque : HitTestBehavior.translucent,
      onPanStart: isDrawing
          ? (d) => provider.startStroke(d.localPosition)
          : null,
      onPanUpdate: isDrawing
          ? (d) => provider.continueStroke(d.localPosition)
          : null,
      onPanEnd: isDrawing ? (_) => provider.endStroke() : null,
      child: CustomPaint(
        painter: _AnnotationPainter(
          committed: provider.currentPageStrokes,
          active: provider.activeStroke,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _AnnotationPainter extends CustomPainter {
  const _AnnotationPainter({
    required this.committed,
    this.active,
  });

  final List<AnnotationStroke> committed;
  final AnnotationStroke? active;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in committed) {
      _drawStroke(canvas, stroke);
    }
    if (active != null) _drawStroke(canvas, active!);
  }

  void _drawStroke(Canvas canvas, AnnotationStroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = Paint()
      ..color = stroke.isEraser ? Colors.white : stroke.color
      ..strokeWidth = stroke.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..blendMode =
          stroke.isEraser ? BlendMode.clear : BlendMode.srcOver;

    if (stroke.isEraser) {
      canvas.saveLayer(null, Paint());
    }

    final path = Path()..moveTo(stroke.points.first.dx, stroke.points.first.dy);
    for (int i = 1; i < stroke.points.length; i++) {
      if (i < stroke.points.length - 1) {
        final mid = Offset(
          (stroke.points[i].dx + stroke.points[i + 1].dx) / 2,
          (stroke.points[i].dy + stroke.points[i + 1].dy) / 2,
        );
        path.quadraticBezierTo(
          stroke.points[i].dx,
          stroke.points[i].dy,
          mid.dx,
          mid.dy,
        );
      } else {
        path.lineTo(stroke.points[i].dx, stroke.points[i].dy);
      }
    }
    canvas.drawPath(path, paint);

    if (stroke.isEraser) canvas.restore();
  }

  @override
  bool shouldRepaint(_AnnotationPainter old) =>
      old.committed != committed || old.active != active;
}
