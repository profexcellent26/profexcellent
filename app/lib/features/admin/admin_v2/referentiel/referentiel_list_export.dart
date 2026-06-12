import 'dart:convert';
import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

/// Export PDF / Excel / CSV pour listes référentiel (EduSchoolConnect).
abstract final class ReferentielListExport {
  static Future<void> sharePdf({
    required String title,
    required List<String> headers,
    required List<List<String>> rows,
    String filename = 'export.pdf',
  }) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Text(title,
              style:
                  pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: headers,
            data: rows,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellAlignment: pw.Alignment.centerLeft,
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          ),
        ],
      ),
    );
    final bytes = await doc.save();
    await Printing.sharePdf(bytes: bytes, filename: filename);
  }

  static Future<void> shareCsv({
    required List<String> headers,
    required List<List<String>> rows,
    String filename = 'export.csv',
  }) async {
    final buf = StringBuffer();
    buf.writeln(headers.map(_csvEscape).join(','));
    for (final r in rows) {
      buf.writeln(r.map(_csvEscape).join(','));
    }
    final bytes = Uint8List.fromList(utf8.encode(buf.toString()));
    await _shareBytes(bytes, filename, 'text/csv');
  }

  static Future<void> shareExcel({
    required List<String> headers,
    required List<List<String>> rows,
    String filename = 'export.xlsx',
  }) async {
    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Sheet1';
    final sheet = excel[sheetName];
    sheet.appendRow([
      for (final h in headers) TextCellValue(h),
    ]);
    for (final row in rows) {
      sheet.appendRow([for (final c in row) TextCellValue(c)]);
    }
    final bytes = excel.encode();
    if (bytes == null) return;
    await _shareBytes(Uint8List.fromList(bytes), filename,
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
  }

  static String _csvEscape(String v) {
    if (v.contains(',') || v.contains('"') || v.contains('\n')) {
      return '"${v.replaceAll('"', '""')}"';
    }
    return v;
  }

  static Future<void> _shareBytes(
    Uint8List bytes,
    String filename,
    String mime,
  ) async {
    final xf = XFile.fromData(
      bytes,
      mimeType: mime,
      name: filename,
    );
    await Share.shareXFiles([xf]);
  }
}
