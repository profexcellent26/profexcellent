import 'package:flutter/material.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

// Backward-compat alias (router references LiveCoursesScreen from etudiant_v2
// for students; for the teacher we provide our own screen here)
class LiveClasseScreen extends StatefulWidget {
  const LiveClasseScreen({super.key});

  @override
  State<LiveClasseScreen> createState() => _LiveClasseScreenState();
}

class _LiveClasseScreenState extends State<LiveClasseScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  bool _sessionActive = false;
  _DrawingTool _activeTool = _DrawingTool.pen;
  Color _activeColor = const Color(0xFF1E3A8A);
  double _strokeWidth = 3;
  final List<_Stroke> _strokes = [];
  _Stroke? _currentStroke;
  List<String> _sharedFiles = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Cours en ligne',
          subtitle: _sessionActive
              ? '🔴  Session en cours'
              : 'Démarrer une session interactive',
          actions: [
            if (!_sessionActive)
              FilledButton.icon(
                onPressed: () => setState(() => _sessionActive = true),
                style: FilledButton.styleFrom(
                    backgroundColor: ProfUiColors.success),
                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                label: const Text('Démarrer session'),
              )
            else
              FilledButton.icon(
                onPressed: () => setState(() => _sessionActive = false),
                style: FilledButton.styleFrom(
                    backgroundColor: ProfUiColors.error),
                icon: const Icon(Icons.stop_rounded, size: 18),
                label: const Text('Terminer session'),
              ),
          ],
        ),
        if (_sessionActive) _SessionBanner(),
        const SizedBox(height: ProfUiSpacing.sm),
        // Tab bar
        Container(
          decoration: BoxDecoration(
            color: c.cardBg,
            borderRadius: BorderRadius.circular(ProfUiRadius.lg),
            border: Border.all(color: c.borderColor),
            boxShadow: ProfUiShadows.card,
          ),
          child: TabBar(
            controller: _tabs,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: ProfUiColors.primary,
              borderRadius: BorderRadius.circular(ProfUiRadius.md),
            ),
            labelColor: const Color(0xFFFFFFFF),
            unselectedLabelColor: c.textSecondary,
            tabs: const [
              Tab(icon: Icon(Icons.draw_outlined), text: 'Tableau blanc'),
              Tab(icon: Icon(Icons.folder_shared_outlined), text: 'Fichiers'),
              Tab(
                  icon: Icon(Icons.videocam_outlined),
                  text: 'Visio-conférence'),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.sm),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _WhiteboardTab(
                strokes: _strokes,
                currentStroke: _currentStroke,
                activeTool: _activeTool,
                activeColor: _activeColor,
                strokeWidth: _strokeWidth,
                onToolChange: (t) => setState(() => _activeTool = t),
                onColorChange: (col) => setState(() => _activeColor = col),
                onStrokeWidthChange: (w) =>
                    setState(() => _strokeWidth = w),
                onPointerDown: (details, size) {
                  setState(() {
                    _currentStroke = _Stroke(
                      points: [details.localPosition],
                      color: _activeTool == _DrawingTool.eraser
                          ? Colors.white
                          : _activeColor,
                      width: _activeTool == _DrawingTool.eraser
                          ? 24
                          : _strokeWidth,
                      isEraser: _activeTool == _DrawingTool.eraser,
                    );
                  });
                },
                onPointerMove: (details) {
                  setState(() {
                    _currentStroke?.points.add(details.localPosition);
                  });
                },
                onPointerUp: (_) {
                  setState(() {
                    if (_currentStroke != null) {
                      _strokes.add(_currentStroke!);
                      _currentStroke = null;
                    }
                  });
                },
                onUndo: () {
                  setState(() {
                    if (_strokes.isNotEmpty) _strokes.removeLast();
                  });
                },
                onClear: () => setState(() => _strokes.clear()),
              ),
              _FilesTab(
                files: _sharedFiles,
                onAdd: () => _importFile(),
                onRemove: (f) =>
                    setState(() => _sharedFiles.remove(f)),
              ),
              _VideoTab(sessionActive: _sessionActive),
            ],
          ),
        ),
      ],
    );
  }

  void _importFile() {
    // In production, this would open a file picker.
    // For now show a dialog to simulate import.
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Importer un fichier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FileTypeOption(
              icon: Icons.picture_as_pdf_outlined,
              label: 'Document PDF',
              onTap: () {
                Navigator.pop(context);
                setState(() => _sharedFiles.add('document.pdf'));
              },
            ),
            _FileTypeOption(
              icon: Icons.image_outlined,
              label: 'Image (PNG / JPG)',
              onTap: () {
                Navigator.pop(context);
                setState(() => _sharedFiles.add('image.png'));
              },
            ),
            _FileTypeOption(
              icon: Icons.description_outlined,
              label: 'Document Word / PPT',
              onTap: () {
                Navigator.pop(context);
                setState(() =>
                    _sharedFiles.add('présentation.pptx'));
              },
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Fermer')),
        ],
      ),
    );
  }
}

// ─── Session banner ───────────────────────────────────────────────────

class _SessionBanner extends StatefulWidget {
  @override
  State<_SessionBanner> createState() => _SessionBannerState();
}

class _SessionBannerState extends State<_SessionBanner> {
  int _seconds = 0;
  late final _ticker = Stream.periodic(const Duration(seconds: 1), (i) => i);
  late final _sub =
      _ticker.listen((_) => setState(() => _seconds++));

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mins = _seconds ~/ 60;
    final secs = _seconds % 60;
    return Container(
      margin: const EdgeInsets.only(bottom: ProfUiSpacing.sm),
      padding: const EdgeInsets.symmetric(
          horizontal: ProfUiSpacing.md, vertical: 10),
      decoration: BoxDecoration(
        color: ProfUiColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(ProfUiRadius.md),
        border: Border.all(
            color: ProfUiColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: const BoxDecoration(
              color: ProfUiColors.success,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '🔴  Session en direct — ${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: ProfUiColors.success,
            ),
          ),
          const Spacer(),
          const Icon(Icons.people_outline, size: 16, color: ProfUiColors.success),
          const SizedBox(width: 4),
          const Text('3 connectés',
              style: TextStyle(
                  fontSize: 13,
                  color: ProfUiColors.success,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─── Whiteboard tab ──────────────────────────────────────────────────

enum _DrawingTool { pen, marker, eraser }

class _Stroke {
  _Stroke({
    required this.points,
    required this.color,
    required this.width,
    this.isEraser = false,
  });
  final List<Offset> points;
  final Color color;
  final double width;
  final bool isEraser;
}

class _WhiteboardTab extends StatelessWidget {
  const _WhiteboardTab({
    required this.strokes,
    required this.currentStroke,
    required this.activeTool,
    required this.activeColor,
    required this.strokeWidth,
    required this.onToolChange,
    required this.onColorChange,
    required this.onStrokeWidthChange,
    required this.onPointerDown,
    required this.onPointerMove,
    required this.onPointerUp,
    required this.onUndo,
    required this.onClear,
  });
  final List<_Stroke> strokes;
  final _Stroke? currentStroke;
  final _DrawingTool activeTool;
  final Color activeColor;
  final double strokeWidth;
  final void Function(_DrawingTool) onToolChange;
  final void Function(Color) onColorChange;
  final void Function(double) onStrokeWidthChange;
  final void Function(PointerDownEvent, Size) onPointerDown;
  final void Function(PointerMoveEvent) onPointerMove;
  final void Function(PointerUpEvent) onPointerUp;
  final VoidCallback onUndo;
  final VoidCallback onClear;

  static const _colors = [
    Color(0xFF1E3A8A),
    Color(0xFF000000),
    Color(0xFFEF4444),
    Color(0xFF16A34A),
    Color(0xFFF97316),
    Color(0xFF7C3AED),
    Color(0xFFFFFFFF),
  ];

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return ProfWhiteCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Toolbar
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: c.cardBg,
              border: Border(
                  bottom: BorderSide(color: c.borderColor)),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(ProfUiRadius.lg)),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Tools
                _ToolBtn(
                  icon: Icons.edit_outlined,
                  label: 'Stylo',
                  selected: activeTool == _DrawingTool.pen,
                  onTap: () => onToolChange(_DrawingTool.pen),
                ),
                _ToolBtn(
                  icon: Icons.brush_outlined,
                  label: 'Marqueur',
                  selected: activeTool == _DrawingTool.marker,
                  onTap: () => onToolChange(_DrawingTool.marker),
                ),
                _ToolBtn(
                  icon: Icons.auto_fix_high_outlined,
                  label: 'Gomme',
                  selected: activeTool == _DrawingTool.eraser,
                  onTap: () => onToolChange(_DrawingTool.eraser),
                ),
                const VerticalDivider(width: 20, indent: 4, endIndent: 4),
                // Colors
                for (final col in _colors)
                  GestureDetector(
                    onTap: () => onColorChange(col),
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: col,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: activeColor == col
                              ? ProfUiColors.primary
                              : c.borderColor,
                          width: activeColor == col ? 2.5 : 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF000000)
                                .withValues(alpha: 0.1),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                const VerticalDivider(width: 20, indent: 4, endIndent: 4),
                // Stroke width
                SizedBox(
                  width: 120,
                  child: Slider(
                    min: 1,
                    max: 20,
                    value: strokeWidth,
                    onChanged: onStrokeWidthChange,
                    activeColor: ProfUiColors.primary,
                  ),
                ),
                const VerticalDivider(width: 20, indent: 4, endIndent: 4),
                // Actions
                IconButton(
                  tooltip: 'Annuler',
                  icon: const Icon(Icons.undo_rounded),
                  onPressed: onUndo,
                ),
                IconButton(
                  tooltip: 'Effacer tout',
                  icon: const Icon(Icons.delete_sweep_outlined,
                      color: Color(0xFFEF4444)),
                  onPressed: onClear,
                ),
              ],
            ),
          ),
          // Canvas
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(ProfUiRadius.lg)),
              child: Container(
                color: const Color(0xFFFAFAFA),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => onPointerDown(
                      e,
                      Size(
                        MediaQuery.sizeOf(context).width,
                        MediaQuery.sizeOf(context).height,
                      )),
                  onPointerMove: onPointerMove,
                  onPointerUp: onPointerUp,
                  child: CustomPaint(
                    painter: _WhiteboardPainter(
                      strokes: strokes,
                      currentStroke: currentStroke,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolBtn extends StatelessWidget {
  const _ToolBtn({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? ProfUiColors.primary
                : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(ProfUiRadius.sm),
          ),
          child: Icon(
            icon,
            size: 20,
            color: selected
                ? const Color(0xFFFFFFFF)
                : ProfUiColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WhiteboardPainter extends CustomPainter {
  const _WhiteboardPainter({required this.strokes, this.currentStroke});
  final List<_Stroke> strokes;
  final _Stroke? currentStroke;

  @override
  void paint(Canvas canvas, Size size) {
    _paintStrokes(canvas, strokes);
    if (currentStroke != null) _paintStrokes(canvas, [currentStroke!]);
  }

  void _paintStrokes(Canvas canvas, List<_Stroke> list) {
    for (final stroke in list) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = stroke.color
        ..strokeWidth = stroke.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke
        ..blendMode =
            stroke.isEraser ? BlendMode.clear : BlendMode.srcOver;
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
  bool shouldRepaint(_WhiteboardPainter old) =>
      old.strokes != strokes || old.currentStroke != currentStroke;
}

// ─── Files tab ───────────────────────────────────────────────────────

class _FilesTab extends StatelessWidget {
  const _FilesTab({
    required this.files,
    required this.onAdd,
    required this.onRemove,
  });
  final List<String> files;
  final VoidCallback onAdd;
  final void Function(String) onRemove;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return ProfWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: ProfSectionHeader(
                  title: 'Fichiers partagés',
                  icon: Icons.folder_shared_outlined,
                ),
              ),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text('Importer'),
              ),
            ],
          ),
          const SizedBox(height: ProfUiSpacing.md),
          if (files.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.folder_open_outlined,
                        size: 64,
                        color: ProfUiColors.primary.withValues(alpha: 0.3)),
                    const SizedBox(height: 16),
                    Text('Aucun fichier partagé',
                        style: TextStyle(
                            color: c.textSecondary, fontSize: 16)),
                    const SizedBox(height: 8),
                    Text(
                        'Importez des PDF, images ou documents pour\nles partager pendant la session.',
                        textAlign: TextAlign.center,
                        style:
                            TextStyle(color: c.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.separated(
                itemCount: files.length,
                separatorBuilder: (_, __) =>
                    Divider(height: 1, color: c.borderColor),
                itemBuilder: (_, i) {
                  final f = files[i];
                  final isPdf = f.endsWith('.pdf');
                  final isImage =
                      f.endsWith('.png') || f.endsWith('.jpg');
                  return ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isPdf
                            ? const Color(0xFFFEE2E2)
                            : isImage
                                ? const Color(0xFFDBEAFE)
                                : const Color(0xFFEDE9FE),
                        borderRadius:
                            BorderRadius.circular(ProfUiRadius.sm),
                      ),
                      child: Icon(
                        isPdf
                            ? Icons.picture_as_pdf_outlined
                            : isImage
                                ? Icons.image_outlined
                                : Icons.description_outlined,
                        color: isPdf
                            ? const Color(0xFF991B1B)
                            : isImage
                                ? const Color(0xFF1D4ED8)
                                : const Color(0xFF7C3AED),
                        size: 22,
                      ),
                    ),
                    title: Text(f,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600)),
                    subtitle: Text('Partagé pendant la session',
                        style: TextStyle(
                            fontSize: 12, color: c.textSecondary)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Ouvrir',
                          icon: Icon(Icons.open_in_new_outlined,
                              size: 20, color: ProfUiColors.primary),
                          onPressed: () {},
                        ),
                        IconButton(
                          tooltip: 'Supprimer',
                          icon: Icon(Icons.close_rounded,
                              size: 20, color: ProfUiColors.error),
                          onPressed: () => onRemove(f),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _FileTypeOption extends StatelessWidget {
  const _FileTypeOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: ProfUiColors.primary),
      title: Text(label),
      onTap: onTap,
    );
  }
}

// ─── Video tab ───────────────────────────────────────────────────────

class _VideoTab extends StatelessWidget {
  const _VideoTab({required this.sessionActive});
  final bool sessionActive;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return ProfWhiteCard(
      child: Column(
        children: [
          const ProfSectionHeader(
            title: 'Visio-conférence',
            icon: Icons.videocam_outlined,
          ),
          const SizedBox(height: ProfUiSpacing.md),
          if (!sessionActive)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: ProfUiColors.primaryLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.videocam_outlined,
                          size: 64, color: ProfUiColors.primary),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Démarrez une session pour activer la visio',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: ProfUiColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Cliquez sur "Démarrer session" en haut pour\nlancer le cours en ligne avec vos étudiants.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 14, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: Column(
                children: [
                  // Simulated video area
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1F2937),
                        borderRadius:
                            BorderRadius.circular(ProfUiRadius.lg),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.videocam_outlined,
                                    size: 64,
                                    color: Color(0xFF9CA3AF)),
                                const SizedBox(height: 12),
                                const Text(
                                  'Votre caméra est active',
                                  style: TextStyle(
                                    color: Color(0xFFD1D5DB),
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Self view (PiP)
                          Positioned(
                            right: 16,
                            bottom: 16,
                            child: Container(
                              width: 120,
                              height: 80,
                              decoration: BoxDecoration(
                                color: const Color(0xFF374151),
                                borderRadius: BorderRadius.circular(
                                    ProfUiRadius.md),
                                border: Border.all(
                                    color: const Color(0xFF4B5563)),
                              ),
                              child: const Center(
                                child: Icon(Icons.person_outline,
                                    color: Color(0xFF9CA3AF), size: 32),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: ProfUiSpacing.sm),
                  // Controls
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _VideoControl(
                          icon: Icons.mic_outlined, label: 'Micro'),
                      const SizedBox(width: 12),
                      _VideoControl(
                          icon: Icons.videocam_outlined, label: 'Caméra'),
                      const SizedBox(width: 12),
                      _VideoControl(
                          icon: Icons.screen_share_outlined,
                          label: 'Partager écran'),
                      const SizedBox(width: 12),
                      _VideoControl(
                          icon: Icons.record_voice_over_outlined,
                          label: 'Enregistrer'),
                      const SizedBox(width: 12),
                      _VideoControl(
                          icon: Icons.people_outline, label: 'Participants',
                          badge: '3'),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _VideoControl extends StatefulWidget {
  const _VideoControl({required this.icon, required this.label, this.badge});
  final IconData icon;
  final String label;
  final String? badge;

  @override
  State<_VideoControl> createState() => _VideoControlState();
}

class _VideoControlState extends State<_VideoControl> {
  bool _active = true;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.label,
      child: GestureDetector(
        onTap: () => setState(() => _active = !_active),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: _active
                    ? const Color(0xFF374151)
                    : ProfUiColors.error,
                shape: BoxShape.circle,
              ),
              child: Icon(widget.icon,
                  color: const Color(0xFFFFFFFF), size: 24),
            ),
            if (widget.badge != null)
              Positioned(
                top: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 1),
                  decoration: const BoxDecoration(
                    color: Color(0xFFEF4444),
                    shape: BoxShape.circle,
                  ),
                  child: Text(widget.badge!,
                      style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.w700)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
