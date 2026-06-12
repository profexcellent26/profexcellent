// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, ImageByteFormat;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'drawing_models.dart';
import 'whiteboard_download.dart';
import 'whiteboard_elements.dart';
import 'whiteboard_graph_painter.dart';
import 'whiteboard_host_controller.dart';

// ─── Intents (keyboard) ─────────────────────────────────────────────────────

class _UndoIntent extends Intent {
  const _UndoIntent();
}

class _RedoIntent extends Intent {
  const _RedoIntent();
}

enum _DrawTool { pen, highlighter, line, arrow, rect, circle, text, eraser }

class _BoardSnapshot {
  _BoardSnapshot({required this.pages, required this.pageIndex});

  final List<PageBoardState> pages;
  final int pageIndex;

  _BoardSnapshot cloneStructure() => _BoardSnapshot(
        pages: pages.map((p) => p.clone()).toList(),
        pageIndex: pageIndex,
      );
}

/// Interactive whiteboard with teaching tools, pages, undo/redo, zoom/pan, exports.
class WhiteboardWidget extends StatefulWidget {
  const WhiteboardWidget({
    super.key,
    this.transparentBackground = false,
    this.onStrokesJsonChanged,
    this.onStrokeCompleted,
    this.onClear,
    this.incoming,
    this.hostController,
    this.onShareBoardSnapshot,
  });

  final bool transparentBackground;
  final ValueChanged<String>? onStrokesJsonChanged;

  final ValueChanged<Map<String, dynamic>>? onStrokeCompleted;
  final VoidCallback? onClear;
  final Stream<Map<String, dynamic>>? incoming;

  /// Live workspace hooks exports / share from the top bar.
  final WhiteboardHostController? hostController;

  /// Optional hook when teacher shares board (PNG bytes); integrate FCM / API here.
  final Future<void> Function(Uint8List pngBytes)? onShareBoardSnapshot;

  @override
  State<WhiteboardWidget> createState() => _WhiteboardWidgetState();
}

class _WhiteboardWidgetState extends State<WhiteboardWidget> {
  static const _historyCap = 30;
  static const _maxPages = 10;
  static const _eraserRadius = 22.0;
  static const _zoomMin = 0.25;
  static const _zoomMax = 4.0;

  final TransformationController _xf = TransformationController();
  final FocusNode _focusNode = FocusNode(skipTraversal: true, debugLabel: 'whiteboard');
  final GlobalKey _captureKey = GlobalKey();

  final List<PageBoardState> _pages = [PageBoardState.empty()];
  int _pageIndex = 0;

  final List<_BoardSnapshot> _undoStack = [];
  final List<_BoardSnapshot> _redoStack = [];

  _DrawTool _tool = _DrawTool.pen;
  Color _color = Colors.black;
  double _strokeWidth = 2;
  double _highlighterOpacity = 0.55;
  bool _darkBoard = false;

  bool _eraseUndoPrimed = false;
  Offset? _eraserScenePos;

  bool _middlePan = false;
  Offset? _middlePanLast;

  bool _stickyAwaitTap = false;
  Offset _symbolInsertAnchor = const Offset(120, 120);

  bool _panelTable = false;
  bool _panelMath = false;
  bool _panelGraph = false;

  int _tableRows = 3;
  int _tableCols = 3;
  TablePreset _tablePreset = TablePreset.blank;

  final List<TextEditingController> _graphCtrls =
      List.generate(4, (_) => TextEditingController());
  final List<Color> _graphColors = [
    Colors.deepPurple,
    Colors.teal,
    Colors.orange,
    Colors.pink,
  ];
  double _graphXMin = -10;
  double _graphXMax = 10;
  bool _graphAutoY = true;
  double? _graphYMin;
  double? _graphYMax;

  Offset? _shapeStart;
  Offset? _shapeCurrent;
  List<Offset>? _freeDraft;

  StreamSubscription<Map<String, dynamic>>? _incomingSub;

  static const _palette16 = <Color>[
    Color(0xFF000000),
    Color(0xFFFFFFFF),
    Color(0xFF424242),
    Color(0xFFE0E0E0),
    Color(0xFFE53935),
    Color(0xFFB71C1C),
    Color(0xFFFF9800),
    Color(0xFFFFEB3B),
    Color(0xFF4CAF50),
    Color(0xFF1B5E20),
    Color(0xFF00BCD4),
    Color(0xFF1976D2),
    Color(0xFF0D47A1),
    Color(0xFF7E57C2),
    Color(0xFFF06292),
    Color(0xFF795548),
  ];

  static const _strokePresets = [0.5, 1.0, 2.0, 4.0, 8.0];

  PageBoardState get _page => _pages[_pageIndex];

  @override
  void initState() {
    super.initState();
    _incomingSub = widget.incoming?.listen(_handleIncoming);
    widget.hostController?.bind(
      exportCurrentPagePng: _exportCurrentPng,
      exportAllPagesPdf: _exportAllPdf,
      shareWithStudents: _shareBoardFromCapture,
    );
  }

  @override
  void didUpdateWidget(covariant WhiteboardWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.incoming != widget.incoming) {
      _incomingSub?.cancel();
      _incomingSub = widget.incoming?.listen(_handleIncoming);
    }
    if (oldWidget.hostController != widget.hostController) {
      oldWidget.hostController?.unbind();
      widget.hostController?.bind(
        exportCurrentPagePng: _exportCurrentPng,
        exportAllPagesPdf: _exportAllPdf,
        shareWithStudents: _shareBoardFromCapture,
      );
    }
  }

  @override
  void dispose() {
    widget.hostController?.unbind();
    _incomingSub?.cancel();
    _xf.dispose();
    _focusNode.dispose();
    for (final c in _graphCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  _BoardSnapshot _capture() => _BoardSnapshot(pages: _pages.map((p) => p.clone()).toList(), pageIndex: _pageIndex);

  void _pushHistory() {
    _undoStack.add(_capture());
    _redoStack.clear();
    while (_undoStack.length > _historyCap) {
      _undoStack.removeAt(0);
    }
  }

  void _restore(_BoardSnapshot snap) {
    _pages
      ..clear()
      ..addAll(snap.pages.map((p) => p.clone()));
    _pageIndex = snap.pageIndex.clamp(0, math.max(0, _pages.length - 1));
  }

  void _historyUndo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_capture());
    final prev = _undoStack.removeLast();
    setState(() => _restore(prev));
    _emit();
  }

  void _historyRedo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_capture());
    final next = _redoStack.removeLast();
    setState(() => _restore(next));
    _emit();
  }

  void _finishEraseGesture() => _eraseUndoPrimed = false;

  void _handleIncoming(Map<String, dynamic> envelope) {
    final type = envelope['type'];
    if (type == 'whiteboard_stroke') {
      final raw = envelope['stroke'];
      if (raw is Map<String, dynamic>) {
        final s = strokeFromJson(raw);
        if (s != null) {
          setState(() => _page.strokes.add(s));
          widget.onStrokesJsonChanged?.call(strokesToJsonString(_page.strokes));
        }
      }
    } else if (type == 'whiteboard_clear') {
      setState(() => _page.strokes.clear());
      widget.onStrokesJsonChanged?.call(strokesToJsonString(_page.strokes));
    }
  }

  void _broadcastLastStroke() {
    final cb = widget.onStrokeCompleted;
    if (cb == null || _page.strokes.isEmpty) return;
    cb(_page.strokes.last.toJson());
  }

  void _emit() => widget.onStrokesJsonChanged?.call(strokesToJsonString(_page.strokes));

  Color get _bg => widget.transparentBackground
      ? Colors.transparent
      : (_darkBoard ? const Color(0xFF1E1E2E) : Colors.white);

  double _sceneScale() => _xf.value.getMaxScaleOnAxis().clamp(_zoomMin, _zoomMax);

  void _zoomWheel(double scrollDy, Offset focalViewport) {
    final factor = scrollDy > 0 ? 1 / 1.1 : 1.1;
    _zoomBy(factor, focalViewport);
  }

  void _zoomBy(double scaleDelta, Offset focalViewport) {
    final matrix = _xf.value.clone();
    final currentScale = matrix.getMaxScaleOnAxis();
    final nextScale = (currentScale * scaleDelta).clamp(_zoomMin, _zoomMax);
    final applied = nextScale / currentScale;
    if ((applied - 1).abs() < 1e-6) return;

    final inverted = Matrix4.inverted(matrix);
    final focalScene = MatrixUtils.transformPoint(inverted, focalViewport);

    matrix.translate(focalScene.dx, focalScene.dy);
    matrix.scale(applied);
    matrix.translate(-focalScene.dx, -focalScene.dy);
    _xf.value = matrix;
    setState(() {});
  }

  void _resetView() {
    _xf.value = Matrix4.identity();
    setState(() {});
  }

  bool _strokeHit(Offset p, DrawingStroke s, double radius) {
    switch (s) {
      case FreehandStroke(:final points):
        return points.any((q) => (q - p).distance < radius);
      case LineStroke(:final start, :final end):
        return _distPointToSegment(p, start, end) < radius;
      case RectStroke(:final rect):
        return rect.inflate(radius * 0.4).contains(p);
      case OvalStroke(:final rect):
        return rect.inflate(radius * 0.4).contains(p);
      case TextStroke(:final offset, :final text, :final fontSize):
        final r = Rect.fromLTWH(
          offset.dx - 4,
          offset.dy - 4,
          math.min(600.0, text.length * fontSize * 0.55),
          fontSize + 12,
        );
        return r.contains(p);
    }
  }

  double _distPointToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final ap = p - a;
    final t = (ap.dx * ab.dx + ap.dy * ab.dy) / (ab.dx * ab.dx + ab.dy * ab.dy + 1e-6);
    final tt = t.clamp(0.0, 1.0);
    final proj = Offset(a.dx + ab.dx * tt, a.dy + ab.dy * tt);
    return (p - proj).distance;
  }

  /// Stroke-by-stroke eraser (scene coords).
  void _eraseAtScene(Offset scene) {
    if (!_eraseUndoPrimed) {
      _pushHistory();
      _eraseUndoPrimed = true;
    }
    final before = _page.strokes.length;
    _page.strokes.removeWhere((s) => _strokeHit(scene, s, _eraserRadius));
    if (_page.strokes.length != before) {
      _emit();
      setState(() {});
    }
  }

  Future<void> _confirmClearBoard() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clear entire board?'),
        content: const Text('All strokes and objects on this page will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true && mounted) {
      _pushHistory();
      setState(() {
        _page.strokes.clear();
        _page.tables.clear();
        _page.notes.clear();
        _page.graphs.clear();
      });
      _emit();
      widget.onClear?.call();
    }
  }

  Future<void> _exportCurrentPng() async {
    final bytes = await _capturePngBytes();
    if (!mounted || bytes == null) return;
    await triggerBoardDownload(bytes, 'whiteboard_page_${_pageIndex + 1}.png', 'image/png');
  }

  Future<void> _exportAllPdf() async {
    final saved = _pageIndex;
    final imgs = <Uint8List>[];
    for (var i = 0; i < _pages.length; i++) {
      setState(() => _pageIndex = i);
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(Duration.zero);
      final b = await _capturePngBytes();
      if (b != null) imgs.add(b);
    }
    if (mounted) setState(() => _pageIndex = saved);
    if (imgs.isEmpty) return;

    final doc = pw.Document();
    for (final png in imgs) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4.landscape,
          margin: pw.EdgeInsets.zero,
          build: (ctx) => pw.Center(child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain)),
        ),
      );
    }
    final pdfBytes = await doc.save();
    await triggerBoardDownload(pdfBytes, 'whiteboard_all_pages.pdf', 'application/pdf');
  }

  Future<void> _shareBoard(Uint8List snapshot) async {
    await widget.onShareBoardSnapshot?.call(snapshot);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Board snapshot prepared — students will be notified when the stream is connected.')),
      );
    }
  }

  Future<void> _shareBoardFromCapture() async {
    final bytes = await _capturePngBytes();
    if (bytes != null) await _shareBoard(bytes);
  }

  Future<Uint8List?> _capturePngBytes() async {
    final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final img = await boundary.toImage(pixelRatio: View.of(context).devicePixelRatio.clamp(1.0, 3.0));
    final bd = await img.toByteData(format: ImageByteFormat.png);
    return bd?.buffer.asUint8List();
  }

  void _insertMathSymbol(String symbol) {
    _pushHistory();
    setState(() {
      _page.strokes.add(TextStroke(
        offset: _symbolInsertAnchor,
        text: symbol,
        color: _color,
        fontSize: 24,
      ));
    });
    _emit();
    _broadcastLastStroke();
  }

  void _addStickyAt(Offset scene) {
    _pushHistory();
    final colors = const [
      Color(0xFFFFF59D),
      Color(0xFFC8E6C9),
      Color(0xFFBBDEFB),
      Color(0xFFF8BBD0),
      Color(0xFFFFCC80),
    ];
    final note = StickyNoteData.create(topLeft: scene - const Offset(40, 50), color: colors[_page.notes.length % colors.length]);
    setState(() => _page.notes.add(note));
  }

  void _insertTableCentered() {
    final ctx = _captureKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return;
    final size = box.size;
    final focal = Offset(size.width / 2, size.height / 2);
    final inv = Matrix4.inverted(_xf.value);
    final scene = MatrixUtils.transformPoint(inv, focal);
    final w = 80.0 * _tableCols;
    final h = 36.0 * _tableRows;
    final rect = Rect.fromLTWH(scene.dx - w / 2, scene.dy - h / 2, w, h);
    _pushHistory();
    setState(() {
      _page.tables.add(BoardTableData.create(
        rect: rect,
        rows: _tableRows,
        cols: _tableCols,
        borderColor: _color,
        preset: _tablePreset,
      ));
    });
    setState(() => _panelTable = false);
  }

  void _plotGraph() {
    final specs = <GraphFunctionSpec>[];
    for (var i = 0; i < 4; i++) {
      final t = _graphCtrls[i].text.trim();
      if (t.isNotEmpty) {
        specs.add(GraphFunctionSpec(expression: t, color: _graphColors[i]));
      }
    }
    if (specs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter at least one function.')));
      return;
    }

    final ctx = _captureKey.currentContext;
    if (ctx == null) return;
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null) return;
    final focal = Offset(box.size.width / 2, box.size.height / 2);
    final inv = Matrix4.inverted(_xf.value);
    final scene = MatrixUtils.transformPoint(inv, focal);

    _pushHistory();
    setState(() {
      _page.graphs.add(BoardGraphData.createCentered(
        center: scene,
        size: const Size(380, 260),
        functions: specs,
        xMin: _graphXMin,
        xMax: _graphXMax,
        autoY: _graphAutoY,
        yMin: _graphYMin,
        yMax: _graphYMax,
      ));
    });
    setState(() => _panelGraph = false);
  }

  void _handlePanStart(DragStartDetails d) {
    _finishEraseGesture();
    final scene = MatrixUtils.transformPoint(Matrix4.inverted(_xf.value), d.localPosition);

    if (_stickyAwaitTap) {
      _addStickyAt(scene);
      _stickyAwaitTap = false;
      setState(() {});
      return;
    }

    _symbolInsertAnchor = scene;

    switch (_tool) {
      case _DrawTool.pen:
      case _DrawTool.highlighter:
        _pushHistory();
        _freeDraft = [scene];
      case _DrawTool.line:
      case _DrawTool.arrow:
      case _DrawTool.rect:
      case _DrawTool.circle:
        _pushHistory();
        _shapeStart = scene;
        _shapeCurrent = scene;
      case _DrawTool.text:
        _showTextDialog(scene);
      case _DrawTool.eraser:
        _eraseAtScene(scene);
    }
    setState(() {});
  }

  void _handlePanUpdate(DragUpdateDetails d) {
    final scene = MatrixUtils.transformPoint(Matrix4.inverted(_xf.value), d.localPosition);
    switch (_tool) {
      case _DrawTool.pen:
      case _DrawTool.highlighter:
        _freeDraft?.add(scene);
      case _DrawTool.line:
      case _DrawTool.arrow:
      case _DrawTool.rect:
      case _DrawTool.circle:
        _shapeCurrent = scene;
      case _DrawTool.eraser:
        _eraseAtScene(scene);
      case _DrawTool.text:
        break;
    }
    setState(() {});
  }

  void _handlePanEnd(DragEndDetails _) {
    _finishEraseGesture();
    switch (_tool) {
      case _DrawTool.pen:
      case _DrawTool.highlighter:
        final pts = _freeDraft;
        _freeDraft = null;
        if (pts != null && pts.length >= 2) {
          _page.strokes.add(
            FreehandStroke(
              points: List.from(pts),
              color: _color,
              width: _strokeWidth,
              highlighter: _tool == _DrawTool.highlighter,
              opacity: _tool == _DrawTool.highlighter ? _highlighterOpacity.clamp(0.2, 1.0) : 1.0,
            ),
          );
          _emit();
          _broadcastLastStroke();
        }
      case _DrawTool.line:
      case _DrawTool.arrow:
        final a = _shapeStart;
        final b = _shapeCurrent;
        _shapeStart = null;
        _shapeCurrent = null;
        if (a != null && b != null && (a - b).distance > 4) {
          _page.strokes.add(LineStroke(
            start: a,
            end: b,
            color: _color,
            width: _strokeWidth,
            arrow: _tool == _DrawTool.arrow,
          ));
          _emit();
          _broadcastLastStroke();
        }
      case _DrawTool.rect:
        final a = _shapeStart;
        final b = _shapeCurrent;
        _shapeStart = null;
        _shapeCurrent = null;
        if (a != null && b != null) {
          _page.strokes.add(RectStroke(rect: Rect.fromPoints(a, b), color: _color, width: _strokeWidth));
          _emit();
          _broadcastLastStroke();
        }
      case _DrawTool.circle:
        final a = _shapeStart;
        final b = _shapeCurrent;
        _shapeStart = null;
        _shapeCurrent = null;
        if (a != null && b != null) {
          _page.strokes.add(OvalStroke(rect: Rect.fromPoints(a, b), color: _color, width: _strokeWidth));
          _emit();
          _broadcastLastStroke();
        }
      case _DrawTool.text:
      case _DrawTool.eraser:
        break;
    }
    setState(() {});
  }

  Future<void> _showTextDialog(Offset at) async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Text'),
        content: TextField(controller: ctrl, autofocus: true, decoration: const InputDecoration(hintText: 'Your text')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: const Text('Place')),
        ],
      ),
    );
    if (text != null && text.trim().isNotEmpty && mounted) {
      _pushHistory();
      _page.strokes.add(TextStroke(offset: at, text: text.trim(), color: _color, fontSize: 18));
      _emit();
      _broadcastLastStroke();
      setState(() {});
    }
  }

  DrawingStroke? get _draftStroke {
    if (_freeDraft != null && _freeDraft!.length >= 2) {
      return FreehandStroke(
        points: List.from(_freeDraft!),
        color: _color,
        width: _strokeWidth,
        highlighter: _tool == _DrawTool.highlighter,
        opacity: _tool == _DrawTool.highlighter ? _highlighterOpacity.clamp(0.2, 1.0) : 1.0,
      );
    }
    final a = _shapeStart;
    final b = _shapeCurrent;
    if (a != null && b != null) {
      switch (_tool) {
        case _DrawTool.line:
          return LineStroke(start: a, end: b, color: _color, width: _strokeWidth);
        case _DrawTool.arrow:
          return LineStroke(start: a, end: b, color: _color, width: _strokeWidth, arrow: true);
        case _DrawTool.rect:
          return RectStroke(rect: Rect.fromPoints(a, b), color: _color, width: _strokeWidth);
        case _DrawTool.circle:
          return OvalStroke(rect: Rect.fromPoints(a, b), color: _color, width: _strokeWidth);
        default:
          break;
      }
    }
    return null;
  }

  void _addPage() {
    if (_pages.length >= _maxPages) return;
    _pushHistory();
    setState(() {
      _pages.add(PageBoardState.empty());
      _pageIndex = _pages.length - 1;
    });
  }

  Widget _pageStrip(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Previous page',
              icon: const Icon(Icons.chevron_left),
              onPressed: _pageIndex > 0 ? () => setState(() => _pageIndex--) : null,
            ),
            Text(
              'Page ${_pageIndex + 1} of ${_pages.length}',
              style: AppTextStyles.small(context).copyWith(fontWeight: FontWeight.w600),
            ),
            IconButton(
              tooltip: 'Next page',
              icon: const Icon(Icons.chevron_right),
              onPressed: _pageIndex < _pages.length - 1 ? () => setState(() => _pageIndex++) : null,
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Add page',
              icon: const Icon(Icons.add_circle_outline),
              onPressed: _pages.length < _maxPages ? _addPage : null,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shortcuts = <ShortcutActivator, Intent>{
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true): const _UndoIntent(),
      const SingleActivator(LogicalKeyboardKey.keyY, control: true): const _RedoIntent(),
      const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): const _RedoIntent(),
    };

    return Shortcuts(
      shortcuts: shortcuts,
      child: Actions(
        actions: {
          _UndoIntent: CallbackAction<_UndoIntent>(onInvoke: (_) {
            _historyUndo();
            return null;
          }),
          _RedoIntent: CallbackAction<_RedoIntent>(onInvoke: (_) {
            _historyRedo();
            return null;
          }),
        },
        child: Focus(
          focusNode: _focusNode,
          autofocus: false,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final h = constraints.maxHeight.isFinite ? constraints.maxHeight : 400.0;
              final w = constraints.maxWidth.isFinite ? constraints.maxWidth : 600.0;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ToolRail(
                    tool: _tool,
                    darkBoard: _darkBoard,
                    palette: _palette16,
                    selectedColor: _color,
                    strokeWidth: _strokeWidth,
                    strokePresets: _strokePresets,
                    highlighterOpacity: _highlighterOpacity,
                    panelTable: _panelTable,
                    panelMath: _panelMath,
                    panelGraph: _panelGraph,
                    stickyAwaiting: _stickyAwaitTap,
                    canRedo: _redoStack.isNotEmpty,
                    onTool: (t) => setState(() {
                      _finishEraseGesture();
                      _tool = t;
                      _stickyAwaitTap = false;
                      _panelTable = _panelMath = _panelGraph = false;
                    }),
                    onEraserLongPress: _confirmClearBoard,
                    onToggleBoard: () => setState(() => _darkBoard = !_darkBoard),
                    onPickColor: (c) => setState(() => _color = c),
                    onWidth: (v) => setState(() => _strokeWidth = v),
                    onHighlighterOpacity: (v) => setState(() => _highlighterOpacity = v),
                    onUndo: _historyUndo,
                    onRedo: _historyRedo,
                    onZoomIn: () => _zoomBy(1.1, Offset(w / 2, h / 2)),
                    onZoomOut: () => _zoomBy(1 / 1.1, Offset(w / 2, h / 2)),
                    onToggleTablePanel: () => setState(() {
                      _panelTable = !_panelTable;
                      _panelMath = _panelGraph = false;
                    }),
                    onToggleMathPanel: () => setState(() {
                      _panelMath = !_panelMath;
                      _panelTable = _panelGraph = false;
                    }),
                    onToggleGraphPanel: () => setState(() {
                      _panelGraph = !_panelGraph;
                      _panelTable = _panelMath = false;
                    }),
                    onStickyMode: () => setState(() {
                      _stickyAwaitTap = true;
                      _panelTable = _panelMath = _panelGraph = false;
                    }),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: AppDecorations.cardRadius,
                      child: Column(
                        children: [
                          Expanded(
                            child: Listener(
                              behavior: HitTestBehavior.translucent,
                              onPointerHover: (e) {
                                if (_tool == _DrawTool.eraser) {
                                  final scene = MatrixUtils.transformPoint(Matrix4.inverted(_xf.value), e.localPosition);
                                  setState(() => _eraserScenePos = scene);
                                  _eraseAtScene(scene);
                                }
                              },
                              onPointerDown: (e) {
                                if (e.buttons == kMiddleMouseButton) {
                                  _middlePan = true;
                                  _middlePanLast = e.localPosition;
                                }
                              },
                              onPointerMove: (e) {
                                if (_middlePan && _middlePanLast != null) {
                                  final d = e.localPosition - _middlePanLast!;
                                  _middlePanLast = e.localPosition;
                                  final m = _xf.value.clone();
                                  m.translate(d.dx, d.dy);
                                  _xf.value = m;
                                  setState(() {});
                                }
                              },
                              onPointerUp: (_) => _middlePan = false,
                              onPointerSignal: (signal) {
                                if (signal is PointerScrollEvent) {
                                  if (HardwareKeyboard.instance.isAltPressed) {
                                    final m = _xf.value.clone();
                                    m.translate(-signal.scrollDelta.dx, -signal.scrollDelta.dy);
                                    _xf.value = m;
                                    setState(() {});
                                    return;
                                  }
                                  if (signal.scrollDelta.dx.abs() > signal.scrollDelta.dy.abs()) {
                                    final m = _xf.value.clone();
                                    m.translate(-signal.scrollDelta.dx * 0.8, 0);
                                    _xf.value = m;
                                    setState(() {});
                                  } else {
                                    _zoomWheel(signal.scrollDelta.dy, signal.localPosition);
                                  }
                                }
                              },
                              child: MouseRegion(
                              onExit: (_) => _finishEraseGesture(),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  InteractiveViewer(
                                    transformationController: _xf,
                                    minScale: _zoomMin,
                                    maxScale: _zoomMax,
                                    constrained: false,
                                    boundaryMargin: const EdgeInsets.all(900),
                                    panAxis: PanAxis.free,
                                    clipBehavior: Clip.none,
                                    trackpadScrollCausesScale: false,
                                    child: RepaintBoundary(
                                      key: _captureKey,
                                      child: SizedBox(
                                        width: w,
                                        height: h,
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            GestureDetector(
                                              behavior: HitTestBehavior.opaque,
                                              onTapDown: (details) {
                                                final scene =
                                                    MatrixUtils.transformPoint(Matrix4.inverted(_xf.value), details.localPosition);
                                                _symbolInsertAnchor = scene;
                                              },
                                              onPanStart: _handlePanStart,
                                              onPanUpdate: _handlePanUpdate,
                                              onPanEnd: _handlePanEnd,
                                              child: CustomPaint(
                                                size: Size(w, h),
                                                painter: WhiteboardPainter(
                                                  strokes: _page.strokes,
                                                  backgroundColor: _bg,
                                                  draft: _draftStroke,
                                                ),
                                              ),
                                            ),
                                            ..._page.tables.map((t) => _TableOverlay(
                                                  key: ValueKey(t.id),
                                                  data: t,
                                                  preset: t.preset,
                                                  onChanged: () => setState(() {}),
                                                  onManipulateStart: _pushHistory,
                                                  onEditCell: (r, c, val) {
                                                    setState(() => t.cells[r][c] = val);
                                                  },
                                                )),
                                            ..._page.notes.map((n) => _StickyOverlay(
                                                  key: ValueKey(n.id),
                                                  note: n,
                                                  onManipulateStart: _pushHistory,
                                                  onChanged: () => setState(() {}),
                                                  onRemove: () {
                                                    _pushHistory();
                                                    setState(() => _page.notes.remove(n));
                                                  },
                                                )),
                                            ..._page.graphs.map((g) => _GraphOverlay(
                                                  key: ValueKey(g.id),
                                                  graph: g,
                                                  axisColor: _darkBoard ? Colors.white70 : Colors.black87,
                                                  gridColor: (_darkBoard ? Colors.white : Colors.black).withValues(alpha: 0.12),
                                                  textColor: _darkBoard ? Colors.white70 : Colors.black54,
                                                  onManipulateStart: _pushHistory,
                                                  onChanged: () => setState(() {}),
                                                )),
                                            if (_tool == _DrawTool.eraser && _eraserScenePos != null)
                                              IgnorePointer(
                                                child: CustomPaint(
                                                  size: Size(w, h),
                                                  painter: _EraserCursorPainter(center: _eraserScenePos!, radius: _eraserRadius),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 8,
                                    right: 8,
                                    child: Material(
                                      color: AppColors.surface.withValues(alpha: 0.95),
                                      elevation: 2,
                                      borderRadius: BorderRadius.circular(8),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '${(_sceneScale() * 100).round()}%',
                                              style: AppTextStyles.small(context).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                                            ),
                                            const SizedBox(width: 8),
                                            TextButton(onPressed: _resetView, child: const Text('Reset view')),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_panelTable)
                                    Positioned(left: 58, top: 72, child: _TableBuilderPanel(
                                      rows: _tableRows,
                                      cols: _tableCols,
                                      preset: _tablePreset,
                                      onRows: (v) => setState(() => _tableRows = v.clamp(1, 10)),
                                      onCols: (v) => setState(() => _tableCols = v.clamp(1, 8)),
                                      onPreset: (p) => setState(() => _tablePreset = p),
                                      onInsert: _insertTableCentered,
                                      onClose: () => setState(() => _panelTable = false),
                                    )),
                                  if (_panelMath)
                                    Positioned(left: 58, top: 72, child: _MathSymbolsPanel(
                                      onPick: _insertMathSymbol,
                                      onClose: () => setState(() => _panelMath = false),
                                    )),
                                  if (_panelGraph)
                                    Positioned(left: 58, top: 72, child: _GraphPanel(
                                      controllers: _graphCtrls,
                                      colors: _graphColors,
                                      xMin: _graphXMin,
                                      xMax: _graphXMax,
                                      autoY: _graphAutoY,
                                      yMin: _graphYMin,
                                      yMax: _graphYMax,
                                      onXMins: (v) => setState(() => _graphXMin = v),
                                      onXMaxs: (v) => setState(() => _graphXMax = v),
                                      onAutoY: (v) => setState(() => _graphAutoY = v),
                                      onYMins: (v) => setState(() => _graphYMin = v),
                                      onYMaxs: (v) => setState(() => _graphYMax = v),
                                      onPlot: _plotGraph,
                                      onClose: () => setState(() => _panelGraph = false),
                                    )),
                                ],
                              ),
                            ),
                          ),
                          ),
                          _pageStrip(context),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ─── Eraser cursor ───────────────────────────────────────────────────────────

class _EraserCursorPainter extends CustomPainter {
  _EraserCursorPainter({required this.center, required this.radius});

  final Offset center;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.blueAccent.withValues(alpha: 0.85);
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(center, radius - 1, Paint()..color = Colors.white.withValues(alpha: 0.3));
  }

  @override
  bool shouldRepaint(covariant _EraserCursorPainter oldDelegate) =>
      oldDelegate.center != center || oldDelegate.radius != radius;
}

// ─── Table overlay ─────────────────────────────────────────────────────────────

class _TableOverlay extends StatelessWidget {
  const _TableOverlay({
    super.key,
    required this.data,
    required this.preset,
    required this.onChanged,
    required this.onManipulateStart,
    required this.onEditCell,
  });

  final BoardTableData data;
  final TablePreset preset;
  final VoidCallback onChanged;
  final VoidCallback onManipulateStart;
  final void Function(int row, int col, String value) onEditCell;

  @override
  Widget build(BuildContext context) {
    final r = data.rect;
    final rh = r.height / data.rows;

    Color headerBg(int row, int col) {
      if (preset == TablePreset.comparison && row == 0) return AppColors.primarySoft.withValues(alpha: 0.55);
      if (preset == TablePreset.schedule && col == 0) return Colors.teal.withValues(alpha: 0.15);
      return Colors.transparent;
    }

    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (_) => onManipulateStart(),
              onPanUpdate: (d) {
                data.rect = data.rect.shift(d.delta);
                onChanged();
              },
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: data.borderColor, width: 2),
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                child: Column(
                  children: [
                    for (var ri = 0; ri < data.rows; ri++)
                      SizedBox(
                        height: rh,
                        child: Row(
                          children: [
                            for (var ci = 0; ci < data.cols; ci++)
                              Expanded(
                                child: GestureDetector(
                                  onTap: () async {
                                    final ctrl = TextEditingController(text: data.cells[ri][ci]);
                                    final ok = await showDialog<String>(
                                      context: context,
                                      builder: (ctx) => AlertDialog(
                                        title: Text('Cell (${ri + 1},${ci + 1})'),
                                        content: TextField(controller: ctrl, autofocus: true, maxLines: 3),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
                                          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: const Text('OK')),
                                        ],
                                      ),
                                    );
                                    if (ok != null) {
                                      onManipulateStart();
                                      onEditCell(ri, ci, ok);
                                    }
                                    onChanged();
                                  },
                                  child: Container(
                                    decoration: BoxDecoration(
                                      border: Border.all(color: data.borderColor.withValues(alpha: 0.35)),
                                      color: headerBg(ri, ci),
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.all(4),
                                    child: Text(
                                      data.cells[ri][ci],
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: GestureDetector(
              onPanStart: (_) => onManipulateStart(),
              onPanUpdate: (d) {
                final rr = data.rect;
                data.rect = Rect.fromLTWH(
                  rr.left,
                  rr.top,
                  (rr.width + d.delta.dx).clamp(120.0, 2400.0),
                  (rr.height + d.delta.dy).clamp(60.0, 1600.0),
                );
                onChanged();
              },
              child: Container(
                width: 18,
                height: 18,
                color: data.borderColor.withValues(alpha: 0.35),
                alignment: Alignment.center,
                child: const Icon(Icons.open_in_full, size: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Sticky note ─────────────────────────────────────────────────────────────

class _StickyOverlay extends StatefulWidget {
  const _StickyOverlay({
    super.key,
    required this.note,
    required this.onManipulateStart,
    required this.onChanged,
    required this.onRemove,
  });

  final StickyNoteData note;
  final VoidCallback onManipulateStart;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  State<_StickyOverlay> createState() => _StickyOverlayState();
}

class _StickyOverlayState extends State<_StickyOverlay> {
  late final TextEditingController _ctrl = TextEditingController(text: widget.note.text);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.note.rect;
    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: GestureDetector(
        onPanStart: (_) => widget.onManipulateStart(),
        onPanUpdate: (d) {
          widget.note.rect = widget.note.rect.shift(d.delta);
          widget.onChanged();
        },
        child: Material(
          elevation: 4,
          color: widget.note.color,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  right: 0,
                  child: IconButton(
                    iconSize: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 28, height: 28),
                    icon: const Icon(Icons.close),
                    onPressed: widget.onRemove,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 22),
                  child: TextField(
                    controller: _ctrl,
                    maxLines: null,
                    decoration: const InputDecoration.collapsed(hintText: 'Note…'),
                    style: const TextStyle(fontSize: 13),
                    onChanged: (v) {
                      widget.note.text = v;
                      widget.onChanged();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Graph overlay ─────────────────────────────────────────────────────────────

class _GraphOverlay extends StatelessWidget {
  const _GraphOverlay({
    super.key,
    required this.graph,
    required this.axisColor,
    required this.gridColor,
    required this.textColor,
    required this.onManipulateStart,
    required this.onChanged,
  });

  final BoardGraphData graph;
  final Color axisColor;
  final Color gridColor;
  final Color textColor;
  final VoidCallback onManipulateStart;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final r = graph.rect;
    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: GestureDetector(
        onPanStart: (_) => onManipulateStart(),
        onPanUpdate: (d) {
          graph.rect = graph.rect.shift(d.delta);
          onChanged();
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: axisColor.withValues(alpha: 0.35)),
            boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black26)],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CustomPaint(
              size: Size(r.width, r.height),
              painter: GraphPlotPainter(
                xMin: graph.xMin,
                xMax: graph.xMax,
                autoY: graph.autoY,
                yMin: graph.yMin,
                yMax: graph.yMax,
                functions: graph.functions,
                axisColor: axisColor,
                gridColor: gridColor,
                textColor: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Floating panels ───────────────────────────────────────────────────────────

class _TableBuilderPanel extends StatelessWidget {
  const _TableBuilderPanel({
    required this.rows,
    required this.cols,
    required this.preset,
    required this.onRows,
    required this.onCols,
    required this.onPreset,
    required this.onInsert,
    required this.onClose,
  });

  final int rows;
  final int cols;
  final TablePreset preset;
  final ValueChanged<int> onRows;
  final ValueChanged<int> onCols;
  final ValueChanged<TablePreset> onPreset;
  final VoidCallback onInsert;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 280),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('Table builder', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close), onPressed: onClose),
                ],
              ),
              Row(
                children: [
                  const Text('Rows'),
                  IconButton(icon: const Icon(Icons.remove), onPressed: () => onRows(rows - 1)),
                  Text('$rows'),
                  IconButton(icon: const Icon(Icons.add), onPressed: () => onRows(rows + 1)),
                ],
              ),
              Row(
                children: [
                  const Text('Cols'),
                  IconButton(icon: const Icon(Icons.remove), onPressed: () => onCols(cols - 1)),
                  Text('$cols'),
                  IconButton(icon: const Icon(Icons.add), onPressed: () => onCols(cols + 1)),
                ],
              ),
              const Text('Preset'),
              DropdownButton<TablePreset>(
                isExpanded: true,
                value: preset,
                items: const [
                  DropdownMenuItem(value: TablePreset.blank, child: Text('Blank table')),
                  DropdownMenuItem(value: TablePreset.comparison, child: Text('Comparison')),
                  DropdownMenuItem(value: TablePreset.schedule, child: Text('Schedule')),
                  DropdownMenuItem(value: TablePreset.grade, child: Text('Grade table')),
                ],
                onChanged: (v) => v != null ? onPreset(v) : null,
              ),
              const SizedBox(height: 8),
              FilledButton(onPressed: onInsert, child: const Text('Insert table')),
            ],
          ),
        ),
      ),
    );
  }
}

class _MathSymbolsPanel extends StatelessWidget {
  const _MathSymbolsPanel({required this.onPick, required this.onClose});

  final ValueChanged<String> onPick;
  final VoidCallback onClose;

  static const _tabs = ['Basic', 'Algebra', 'Greek', 'Geometry', 'Arrows'];

  static const _symbols = <List<String>>[
    ['+', '−', '×', '÷', '=', '≠', '<', '>', '≤', '≥', '±', '∓', '√', '∛', '∞', '%', '‰', '∝'],
    ['x²', 'x³', 'xⁿ', 'x₁', 'x₂', '∑', '∏', '∫', '∬', '∂', '∇', 'Δ', 'lim', '→', '∞', '≈', '≡'],
    ['α', 'β', 'γ', 'δ', 'ε', 'ζ', 'η', 'θ', 'λ', 'μ', 'π', 'σ', 'τ', 'φ', 'ψ', 'ω', 'Γ', 'Δ', 'Θ', 'Λ', 'Σ', 'Φ', 'Ψ', 'Ω'],
    ['∠', '∟', '⊥', '∥', '≅', '∼', '△', '□', '○', '⬡', '∈', '∉', '⊂', '⊃', '∪', '∩', '∅'],
    ['→', '←', '↑', '↓', '↔', '⇒', '⇐', '⇔', '↗', '↘', '↙', '↖', '⟹', '⟺'],
  ];

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: _tabs.length,
      child: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 340,
          height: 360,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TabBar(
                      isScrollable: true,
                      tabs: [for (final t in _tabs) Tab(text: t)],
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close), onPressed: onClose),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    for (final grid in _symbols)
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 6, childAspectRatio: 1.1),
                          itemCount: grid.length,
                          itemBuilder: (_, i) => InkWell(
                            onTap: () => onPick(grid[i]),
                            child: Center(
                              child: Text(grid[i], style: const TextStyle(fontSize: 24)),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GraphPanel extends StatelessWidget {
  const _GraphPanel({
    required this.controllers,
    required this.colors,
    required this.xMin,
    required this.xMax,
    required this.autoY,
    required this.yMin,
    required this.yMax,
    required this.onXMins,
    required this.onXMaxs,
    required this.onAutoY,
    required this.onYMins,
    required this.onYMaxs,
    required this.onPlot,
    required this.onClose,
  });

  final List<TextEditingController> controllers;
  final List<Color> colors;
  final double xMin;
  final double xMax;
  final bool autoY;
  final double? yMin;
  final double? yMax;
  final ValueChanged<double> onXMins;
  final ValueChanged<double> onXMaxs;
  final ValueChanged<bool> onAutoY;
  final ValueChanged<double?> onYMins;
  final ValueChanged<double?> onYMaxs;
  final VoidCallback onPlot;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final yLo = yMin ?? -5.0;
    final yHi = yMax ?? 5.0;

    Widget stepRow(String label, double value, ValueChanged<double> onDelta) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            SizedBox(width: 56, child: Text(label, style: const TextStyle(fontSize: 12))),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              icon: const Icon(Icons.remove, size: 18),
              onPressed: () => onDelta(value - 1),
            ),
            SizedBox(width: 44, child: Text(value.toStringAsFixed(1), textAlign: TextAlign.center)),
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              icon: const Icon(Icons.add, size: 18),
              onPressed: () => onDelta(value + 1),
            ),
          ],
        ),
      );
    }

    return Material(
      elevation: 8,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 320,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('f(x) plotter', style: TextStyle(fontWeight: FontWeight.w600)),
                  const Spacer(),
                  IconButton(icon: const Icon(Icons.close), onPressed: onClose),
                ],
              ),
              const Text('Enter function: f(x) =', style: TextStyle(fontSize: 12)),
              for (var i = 0; i < 4; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[i], shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: controllers[i],
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: i == 0 ? 'e.g. x^2, sin(x), 2*x+3' : 'Optional',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              stepRow('x min', xMin, onXMins),
              stepRow('x max', xMax, onXMaxs),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Auto Y range'),
                value: autoY,
                onChanged: onAutoY,
              ),
              if (!autoY) ...[
                stepRow('y min', yLo, (v) => onYMins(v)),
                stepRow('y max', yHi, (v) => onYMaxs(v)),
              ],
              const SizedBox(height: 8),
              FilledButton(onPressed: onPlot, child: const Text('Plot')),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Left toolbar ──────────────────────────────────────────────────────────────

class _ToolRail extends StatelessWidget {
  const _ToolRail({
    required this.tool,
    required this.darkBoard,
    required this.palette,
    required this.selectedColor,
    required this.strokeWidth,
    required this.strokePresets,
    required this.highlighterOpacity,
    required this.panelTable,
    required this.panelMath,
    required this.panelGraph,
    required this.stickyAwaiting,
    required this.canRedo,
    required this.onTool,
    required this.onEraserLongPress,
    required this.onToggleBoard,
    required this.onPickColor,
    required this.onWidth,
    required this.onHighlighterOpacity,
    required this.onUndo,
    required this.onRedo,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onToggleTablePanel,
    required this.onToggleMathPanel,
    required this.onToggleGraphPanel,
    required this.onStickyMode,
  });

  final _DrawTool tool;
  final bool darkBoard;
  final List<Color> palette;
  final Color selectedColor;
  final double strokeWidth;
  final List<double> strokePresets;
  final double highlighterOpacity;
  final bool panelTable;
  final bool panelMath;
  final bool panelGraph;
  final bool stickyAwaiting;
  final bool canRedo;
  final ValueChanged<_DrawTool> onTool;
  final VoidCallback onEraserLongPress;
  final VoidCallback onToggleBoard;
  final ValueChanged<Color> onPickColor;
  final ValueChanged<double> onWidth;
  final ValueChanged<double> onHighlighterOpacity;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onToggleTablePanel;
  final VoidCallback onToggleMathPanel;
  final VoidCallback onToggleGraphPanel;
  final VoidCallback onStickyMode;

  @override
  Widget build(BuildContext context) {
    Widget toolBtn(_DrawTool t, IconData icon, String tip, {VoidCallback? onLongPress}) {
      final on = tool == t;
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: tip,
          child: Material(
            color: on ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onTool(t),
              onLongPress: onLongPress,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(icon, size: 18, color: on ? AppColors.primary : AppColors.textSecondary),
              ),
            ),
          ),
        ),
      );
    }

    Widget insertBtn({required IconData icon, required String tip, required bool active, required VoidCallback onTap}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Tooltip(
          message: tip,
          child: Material(
            color: active ? AppColors.primarySoft : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(icon, size: 18, color: active ? AppColors.primary : AppColors.textSecondary),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 54,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDecorations.cardRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Draw', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            toolBtn(_DrawTool.pen, Icons.edit_outlined, 'Pen'),
            toolBtn(_DrawTool.highlighter, Icons.brush_outlined, 'Highlighter'),
            toolBtn(_DrawTool.line, Icons.horizontal_rule, 'Line'),
            toolBtn(_DrawTool.arrow, Icons.arrow_right_alt, 'Arrow'),
            toolBtn(_DrawTool.rect, Icons.crop_square_outlined, 'Rectangle'),
            toolBtn(_DrawTool.circle, Icons.circle_outlined, 'Circle'),
            toolBtn(_DrawTool.text, Icons.text_fields, 'Text'),
            toolBtn(_DrawTool.eraser, Icons.auto_fix_normal, 'Eraser\n(long press: clear board)', onLongPress: onEraserLongPress),
            const Divider(height: 14),
            Text('Insert', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            insertBtn(icon: Icons.table_chart_outlined, tip: 'Table builder', active: panelTable, onTap: onToggleTablePanel),
            insertBtn(icon: Icons.functions, tip: 'Math symbols', active: panelMath, onTap: onToggleMathPanel),
            insertBtn(icon: Icons.show_chart, tip: 'Graph', active: panelGraph, onTap: onToggleGraphPanel),
            insertBtn(
              icon: Icons.sticky_note_2_outlined,
              tip: stickyAwaiting ? 'Tap board to place note' : 'Sticky note',
              active: stickyAwaiting,
              onTap: onStickyMode,
            ),
            const Divider(height: 14),
            Text('View', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            Tooltip(
              message: 'Board mode',
              child: IconButton(
                iconSize: 18,
                icon: Icon(darkBoard ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                onPressed: onToggleBoard,
              ),
            ),
            Tooltip(message: 'Zoom +', child: IconButton(iconSize: 18, icon: const Icon(Icons.zoom_in), onPressed: onZoomIn)),
            Tooltip(message: 'Zoom −', child: IconButton(iconSize: 18, icon: const Icon(Icons.zoom_out), onPressed: onZoomOut)),
            const Divider(height: 14),
            Text('Edit', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            IconButton(icon: const Icon(Icons.undo, size: 18), onPressed: onUndo, tooltip: 'Undo (Ctrl+Z)'),
            IconButton(icon: const Icon(Icons.redo, size: 18), onPressed: canRedo ? onRedo : null, tooltip: 'Redo'),
            const Divider(height: 12),
            Text('Colors', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final c in palette)
                  GestureDetector(
                    onTap: () => onPickColor(c),
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selectedColor == c ? AppColors.primary : AppColors.border,
                          width: selectedColor == c ? 2 : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Stroke', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final pw in strokePresets)
                  GestureDetector(
                    onTap: () => onWidth(pw),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.textSecondary,
                        border: Border.all(color: (strokeWidth - pw).abs() < 0.25 ? AppColors.primary : Colors.transparent, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            Slider(
              value: strokeWidth,
              min: 0.5,
              max: 8,
              divisions: 15,
              label: '${strokeWidth.toStringAsFixed(1)} px',
              onChanged: onWidth,
            ),
            Text('Highlighter opacity', style: TextStyle(fontSize: 9, color: AppColors.textMuted)),
            Slider(
              value: highlighterOpacity,
              min: 0.2,
              max: 1,
              label: '${(highlighterOpacity * 100).round()}%',
              onChanged: onHighlighterOpacity,
            ),
          ],
        ),
      ),
    );
  }
}
