import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'whiteboard_widget.dart';

enum _DocKind { none, pdf, spreadsheet, officeNeedsApi }

/// PDF / Excel in-browser viewer; PPTX/DOCX show a hint until backend conversion exists.
class DocumentReaderWidget extends StatefulWidget {
  const DocumentReaderWidget({
    super.key,
    this.onSharePayload,
    this.annotateMode = false,
    this.onAnnotateModeChanged,
  });

  final ValueChanged<Map<String, dynamic>>? onSharePayload;
  final bool annotateMode;
  final ValueChanged<bool>? onAnnotateModeChanged;

  @override
  State<DocumentReaderWidget> createState() => _DocumentReaderWidgetState();
}

class _DocumentReaderWidgetState extends State<DocumentReaderWidget> {
  _DocKind _kind = _DocKind.none;
  Uint8List? _pdfBytes;
  String _fileName = '';
  int _pdfPage = 1;
  int _pdfPageCount = 0;
  double _zoom = 1;

  Excel? _excel;
  String? _sheetName;

  final PdfViewerController _pdfCtrl = PdfViewerController();

  Future<void> _pickFile() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'xlsx', 'pptx', 'docx'],
      withData: true,
    );
    if (r == null || r.files.isEmpty) return;
    final f = r.files.first;
    final bytes = f.bytes;
    final name = f.name;
    if (bytes == null || name.isEmpty) return;

    setState(() {
      _fileName = name;
      _pdfBytes = null;
      _excel = null;
      _sheetName = null;
    });

    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) {
      setState(() {
        _pdfBytes = bytes;
        _kind = _DocKind.pdf;
      });
    } else if (lower.endsWith('.xlsx')) {
      try {
        final ex = Excel.decodeBytes(bytes);
        setState(() {
          _excel = ex;
          _sheetName = ex.tables.keys.isNotEmpty ? ex.tables.keys.first : null;
          _kind = _DocKind.spreadsheet;
        });
      } catch (_) {
        _snack('Impossible de lire ce fichier Excel.');
      }
    } else if (lower.endsWith('.pptx') || lower.endsWith('.docx')) {
      setState(() => _kind = _DocKind.officeNeedsApi);
      _snack('Conversion Office : utilisez l’API documents/convert lorsqu’elle est disponible.');
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  void _share() {
    widget.onSharePayload?.call({'file': _fileName, 'kind': _kind.name, 'page': _pdfPage, 'zoom': _zoom});
    _snack('Document marqué pour partage (brancher WebSocket).');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDecorations.cardRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _toolbar(context),
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(padding: const EdgeInsets.all(8), child: _body()),
                if (widget.annotateMode)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: WhiteboardWidget(transparentBackground: true, onStrokesJsonChanged: (_) {}),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
        color: AppColors.background,
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.upload_file, size: 16),
            label: const Text('Importer'),
          ),
          if (_kind == _DocKind.pdf && _pdfBytes != null) ...[
            IconButton(onPressed: () => _pdfCtrl.previousPage(), icon: const Icon(Icons.chevron_left)),
            IconButton(onPressed: () => _pdfCtrl.nextPage(), icon: const Icon(Icons.chevron_right)),
            Text('Page $_pdfPage / ${_pdfPageCount > 0 ? _pdfPageCount : "?"}', style: AppTextStyles.small(context)),
            IconButton(onPressed: () => setState(() => _zoom = (_zoom * 1.12).clamp(0.5, 3.0)), icon: const Icon(Icons.zoom_in)),
            IconButton(onPressed: () => setState(() => _zoom = (_zoom / 1.12).clamp(0.5, 3.0)), icon: const Icon(Icons.zoom_out)),
          ],
          FilterChip(
            label: Text(widget.annotateMode ? 'Annoter : ON' : 'Annoter'),
            selected: widget.annotateMode,
            onSelected: (v) => widget.onAnnotateModeChanged?.call(v),
          ),
          OutlinedButton.icon(
            onPressed: _fileName.isEmpty ? null : _share,
            icon: const Icon(Icons.share_outlined, size: 16),
            label: const Text('Partager aux élèves'),
          ),
          if (_fileName.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(_fileName, style: AppTextStyles.muted(context), overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_kind) {
      case _DocKind.pdf:
        if (_pdfBytes == null) return _empty();
        return Transform.scale(
          scale: _zoom,
          alignment: Alignment.topCenter,
          child: SfPdfViewer.memory(
            _pdfBytes!,
            controller: _pdfCtrl,
            onDocumentLoaded: (d) => setState(() => _pdfPageCount = d.document.pages.count),
            onPageChanged: (d) => setState(() => _pdfPage = d.newPageNumber),
          ),
        );
      case _DocKind.spreadsheet:
        return _excelTable();
      case _DocKind.officeNeedsApi:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Les présentations Word/PowerPoint nécessitent une conversion serveur.\n'
              'Endpoint : POST /api/teacher/documents/convert',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
        );
      case _DocKind.none:
        return _empty();
    }
  }

  Widget _empty() {
    return Center(
      child: Text(
        'Importez un PDF ou un classeur Excel (.xlsx).',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.textMuted),
      ),
    );
  }

  Widget _excelTable() {
    final ex = _excel;
    final sheet = _sheetName;
    if (ex == null || sheet == null) return _empty();
    final table = ex.tables[sheet];
    if (table == null) return _empty();
    final rows = table.rows;
    if (rows.isEmpty) return _empty();

    final maxRows = rows.length > 80 ? 80 : rows.length;
    var maxCols = 0;
    for (var ri = 0; ri < maxRows; ri++) {
      if (rows[ri].length > maxCols) maxCols = rows[ri].length;
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SingleChildScrollView(
        child: Table(
          border: TableBorder.all(color: AppColors.border),
          children: [
            for (var ri = 0; ri < maxRows; ri++)
              TableRow(
                children: [
                  for (var ci = 0; ci < maxCols; ci++)
                    Padding(
                      padding: const EdgeInsets.all(6),
                      child: Text(
                        ci < rows[ri].length ? rows[ri][ci]?.value?.toString() ?? '' : '',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
