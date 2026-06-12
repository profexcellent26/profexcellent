import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/features/shared/classroom/providers/classroom_provider.dart';
import 'package:profexcellent/features/shared/classroom/screens/lesson_files_screen.dart';
import 'package:profexcellent/features/shared/classroom/screens/classroom_gamification_screen.dart';
import 'package:profexcellent/features/shared/classroom/widgets/annotation_canvas.dart';
import 'package:profexcellent/features/shared/classroom/widgets/drawing_toolbar.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

/// Main classroom viewer: PDF + annotation overlay + toolbar.
/// Route: /school-admin/classroom-viewer/:lessonId
///        /teacher/classroom-viewer/:lessonId
class ClassroomViewerScreen extends StatefulWidget {
  const ClassroomViewerScreen({super.key, required this.lessonId});

  final String lessonId;

  @override
  State<ClassroomViewerScreen> createState() => _ClassroomViewerScreenState();
}

class _ClassroomViewerScreenState extends State<ClassroomViewerScreen> {
  final _pdfKey = GlobalKey<SfPdfViewerState>();
  final PdfViewerController _pdfCtrl = PdfViewerController();
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final cp = context.read<ClassroomProvider>();
      await cp.openLesson(widget.lessonId);
      await cp.loadFiles(widget.lessonId);
      final sp = context.read<StudentProvider>();
      if (sp.classes.isEmpty) await sp.loadClasses();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cp = context.watch<ClassroomProvider>();
    final lesson = cp.currentLesson;

    return Scaffold(
      backgroundColor: const Color(0xFF1E293B),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: Text(
          lesson?.title ?? 'classroom.viewer'.tr(),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        actions: [
          // Files
          IconButton(
            icon: const Icon(Icons.folder_open_outlined),
            tooltip: 'classroom.files'.tr(),
            onPressed: lesson == null
                ? null
                : () => _openSheet(
                      context,
                      LessonFilesScreen(lessonId: lesson.id),
                    ),
          ),
          // Gamification
          IconButton(
            icon: const Icon(Icons.casino_outlined),
            tooltip: 'classroom.tools'.tr(),
            onPressed: lesson == null
                ? null
                : () => _openSheet(
                      context,
                      ClassroomGamificationScreen(
                        lessonId: lesson.id,
                      ),
                    ),
          ),
          // Math tools
          IconButton(
            icon: const Icon(Icons.functions_outlined),
            tooltip: 'classroom.math'.tr(),
            onPressed: () => _showMathSheet(context),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: cp.state == ClassroomUiState.loading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.white))
          : cp.state == ClassroomUiState.error
              ? ProfEmptyState(
                  icon: Icons.error_outline,
                  title: cp.error ?? 'Erreur',
                  subtitle: 'Impossible de charger la leçon.',
                )
              : lesson == null
                  ? const ProfEmptyState(
                      icon: Icons.book_outlined,
                      title: 'Aucune leçon',
                      subtitle: 'Sélectionnez une leçon dans la liste.',
                    )
                  : _buildViewer(context, cp, lesson.pdfUrl),
    );
  }

  Widget _buildViewer(
      BuildContext context, ClassroomProvider cp, String? pdfUrl) {
    return Column(
      children: [
        // ── Drawing toolbar ──────────────────────────────────────────────────
        const SizedBox(height: AppSpacing.xs),
        const DrawingToolbar(),
        const SizedBox(height: AppSpacing.xs),
        // ── PDF + canvas stack ───────────────────────────────────────────────
        Expanded(
          child: Stack(
            children: [
              if (pdfUrl != null && pdfUrl.isNotEmpty)
                SfPdfViewer.network(
                  pdfUrl,
                  key: _pdfKey,
                  controller: _pdfCtrl,
                  enableDoubleTapZooming: true,
                  enableTextSelection: false,
                  onDocumentLoaded: (d) {
                    setState(() => _totalPages = d.document.pages.count);
                  },
                  onPageChanged: (d) {
                    cp.changePage(d.newPageNumber);
                  },
                )
              else
                const Center(
                  child: Text(
                    'Aucun PDF attaché à cette leçon.',
                    style: TextStyle(color: Colors.white60),
                  ),
                ),
              // Annotation overlay
              const AnnotationCanvas(),
            ],
          ),
        ),
        // ── Page navigation ──────────────────────────────────────────────────
        _PageNavBar(
          currentPage: cp.currentPage,
          totalPages: _totalPages,
          onPrev: () {
            if (cp.currentPage > 1) {
              _pdfCtrl.previousPage();
            }
          },
          onNext: () {
            if (cp.currentPage < _totalPages) {
              _pdfCtrl.nextPage();
            }
          },
        ),
      ],
    );
  }

  void _openSheet(BuildContext context, Widget content) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (_, sc) => content,
      ),
    );
  }

  void _showMathSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _MathToolsSheet(),
    );
  }
}

class _PageNavBar extends StatelessWidget {
  const _PageNavBar({
    required this.currentPage,
    required this.totalPages,
    required this.onPrev,
    required this.onNext,
  });

  final int currentPage;
  final int totalPages;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A),
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: currentPage > 1 ? onPrev : null,
            icon: const Icon(Icons.chevron_left, color: Colors.white),
          ),
          Text(
            '$currentPage / $totalPages',
            style: const TextStyle(
                color: Colors.white70,
                fontWeight: FontWeight.w600,
                fontSize: 14),
          ),
          IconButton(
            onPressed: currentPage < totalPages ? onNext : null,
            icon: const Icon(Icons.chevron_right, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

// ── Simple math tools sheet ────────────────────────────────────────────────

class _MathToolsSheet extends StatefulWidget {
  const _MathToolsSheet();

  @override
  State<_MathToolsSheet> createState() => _MathToolsSheetState();
}

class _MathToolsSheetState extends State<_MathToolsSheet> {
  final _calcCtrl = TextEditingController();
  String _result = '';

  void _calculate() {
    // Safe basic evaluator via Dart — real LaTeX needs flutter_math_fork.
    setState(() => _result = '(Résultat affiché ici)');
  }

  static const _formulas = [
    ('Théorème de Pythagore', r'a² + b² = c²'),
    ('Équation du second degré', r'x = (-b ± √(b²-4ac)) / 2a'),
    ('Aire d\'un cercle', r'A = π r²'),
    ('Vitesse', r'v = d / t'),
    ('Loi d\'Ohm', r'U = R × I'),
    ('Énergie cinétique', r'Ec = ½ mv²'),
  ];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Text(
            'Outils mathématiques',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpacing.md),
          // Calculator row
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _calcCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    hintText: 'Expression (ex: 3*4+2)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              FilledButton(
                onPressed: _calculate,
                child: const Text('='),
              ),
            ],
          ),
          if (_result.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text('Résultat: $_result',
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 16)),
          ],
          const SizedBox(height: AppSpacing.md),
          const Text('Formules rapides',
              style:
                  TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: AppSpacing.xs),
          ...(_formulas.map((f) => ListTile(
                dense: true,
                title: Text(f.$1),
                subtitle: Text(
                  f.$2,
                  style: const TextStyle(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600),
                ),
              ))),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }
}
