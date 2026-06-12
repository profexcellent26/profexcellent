import 'package:flutter/material.dart';

import 'drawing_models.dart';

enum TablePreset { blank, comparison, schedule, grade }

class BoardTableData {
  BoardTableData({
    required this.id,
    required this.rect,
    required this.rows,
    required this.cols,
    required this.cells,
    required this.borderColor,
    required this.preset,
  });

  final String id;
  Rect rect;
  final int rows;
  final int cols;
  List<List<String>> cells;
  Color borderColor;
  TablePreset preset;

  BoardTableData clone() => BoardTableData(
        id: id,
        rect: rect,
        rows: rows,
        cols: cols,
        cells: cells.map((r) => List<String>.from(r)).toList(),
        borderColor: borderColor,
        preset: preset,
      );

  static BoardTableData create({
    required Rect rect,
    required int rows,
    required int cols,
    required Color borderColor,
    required TablePreset preset,
  }) {
    final cells = List.generate(rows, (_) => List.generate(cols, (_) => ''));
    _seedPreset(cells, preset);
    return BoardTableData(
      id: 'tbl_${DateTime.now().microsecondsSinceEpoch}',
      rect: rect,
      rows: rows,
      cols: cols,
      cells: cells,
      borderColor: borderColor,
      preset: preset,
    );
  }

  static void _seedPreset(List<List<String>> cells, TablePreset p) {
    if (cells.isEmpty || cells.first.isEmpty) return;
    switch (p) {
      case TablePreset.blank:
        break;
      case TablePreset.comparison:
        for (var c = 0; c < cells[0].length; c++) {
          cells[0][c] = 'Topic ${c + 1}';
        }
        break;
      case TablePreset.schedule:
        for (var r = 0; r < cells.length; r++) {
          cells[r][0] = '${8 + r}:00';
        }
        break;
      case TablePreset.grade:
        if (cells[0].length >= 2) {
          cells[0][cells[0].length - 2] = 'Score';
          cells[0][cells[0].length - 1] = 'Comment';
        }
        break;
    }
  }
}

class StickyNoteData {
  StickyNoteData({
    required this.id,
    required this.rect,
    required this.color,
    required this.text,
  });

  final String id;
  Rect rect;
  Color color;
  String text;

  StickyNoteData clone() => StickyNoteData(id: id, rect: rect, color: color, text: text);

  static StickyNoteData create({
    required Offset topLeft,
    required Color color,
    Size size = const Size(160, 140),
  }) {
    return StickyNoteData(
      id: 'note_${DateTime.now().microsecondsSinceEpoch}',
      rect: Rect.fromLTWH(topLeft.dx, topLeft.dy, size.width, size.height),
      color: color,
      text: '',
    );
  }
}

class GraphFunctionSpec {
  GraphFunctionSpec({required this.expression, required this.color});
  String expression;
  Color color;

  GraphFunctionSpec clone() => GraphFunctionSpec(expression: expression, color: color);
}

class BoardGraphData {
  BoardGraphData({
    required this.id,
    required this.rect,
    required this.xMin,
    required this.xMax,
    required this.autoY,
    this.yMin,
    this.yMax,
    required this.functions,
  });

  final String id;
  Rect rect;
  double xMin;
  double xMax;
  bool autoY;
  double? yMin;
  double? yMax;
  List<GraphFunctionSpec> functions;

  BoardGraphData clone() => BoardGraphData(
        id: id,
        rect: rect,
        xMin: xMin,
        xMax: xMax,
        autoY: autoY,
        yMin: yMin,
        yMax: yMax,
        functions: functions.map((f) => f.clone()).toList(),
      );

  static BoardGraphData createCentered({
    required Offset center,
    required Size size,
    required List<GraphFunctionSpec> functions,
    double xMin = -10,
    double xMax = 10,
    bool autoY = true,
    double? yMin,
    double? yMax,
  }) {
    return BoardGraphData(
      id: 'plot_${DateTime.now().microsecondsSinceEpoch}',
      rect: Rect.fromCenter(center: center, width: size.width, height: size.height),
      xMin: xMin,
      xMax: xMax,
      autoY: autoY,
      yMin: yMin,
      yMax: yMax,
      functions: List.from(functions),
    );
  }
}

/// One whiteboard page: vector strokes plus overlay entities.
class PageBoardState {
  PageBoardState({
    required this.strokes,
    required this.tables,
    required this.notes,
    required this.graphs,
  });

  List<DrawingStroke> strokes;
  List<BoardTableData> tables;
  List<StickyNoteData> notes;
  List<BoardGraphData> graphs;

  factory PageBoardState.empty() => PageBoardState(
        strokes: [],
        tables: [],
        notes: [],
        graphs: [],
      );

  PageBoardState clone() => PageBoardState(
        strokes: List<DrawingStroke>.from(strokes),
        tables: tables.map((t) => t.clone()).toList(),
        notes: notes.map((n) => n.clone()).toList(),
        graphs: graphs.map((g) => g.clone()).toList(),
      );
}
