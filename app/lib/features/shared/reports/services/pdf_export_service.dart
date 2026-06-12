import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:profexcellent/features/shared/students/data/models/student_model.dart';

/// Generates and shares PDF reports using the `pdf` + `printing` packages.
class PdfExportService {
  // ─── Student Progress Report ─────────────────────────────────────────────

  static Future<Uint8List> buildStudentReport({
    required StudentModel student,
    required String schoolName,
    required List<Map<String, dynamic>> grades,
    required List<Map<String, dynamic>> attendance,
    String? teacherNotes,
  }) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.poppinsRegular();
    final bold = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        header: (_) => _buildHeader(student, schoolName, bold),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          pw.SizedBox(height: 16),
          _sectionTitle('Résultats académiques', bold),
          pw.SizedBox(height: 8),
          _gradesTable(grades, font, bold),
          pw.SizedBox(height: 20),
          _sectionTitle('Présences', bold),
          pw.SizedBox(height: 8),
          _attendanceTable(attendance, font, bold),
          if (teacherNotes != null && teacherNotes.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            _sectionTitle('Notes de l\'enseignant', bold),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              child: pw.Text(teacherNotes, style: pw.TextStyle(font: font)),
            ),
          ],
        ],
      ),
    );

    return pdf.save();
  }

  // ─── Class Analytics Report ──────────────────────────────────────────────

  static Future<Uint8List> buildClassReport({
    required String className,
    required String schoolName,
    required String period,
    required List<Map<String, dynamic>> students,
    required Map<String, dynamic> stats,
  }) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.poppinsRegular();
    final bold = await PdfGoogleFonts.poppinsBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: bold),
        header: (_) => _buildClassHeader(className, schoolName, period, bold),
        footer: (ctx) => _buildFooter(ctx),
        build: (context) => [
          pw.SizedBox(height: 16),
          _statsRow(stats, font, bold),
          pw.SizedBox(height: 20),
          _sectionTitle('Tableau des élèves', bold),
          pw.SizedBox(height: 8),
          _studentsTable(students, font, bold),
        ],
      ),
    );

    return pdf.save();
  }

  // ─── Share / Print ───────────────────────────────────────────────────────

  static Future<void> sharePdf(Uint8List bytes, String fileName) async {
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  static Future<void> printPdf(Uint8List bytes) async {
    await Printing.layoutPdf(onLayout: (_) => bytes);
  }

  // ─── Private builders ────────────────────────────────────────────────────

  static pw.Widget _buildHeader(
      StudentModel s, String school, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            bottom: pw.BorderSide(color: PdfColors.indigo700, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(school,
                  style: pw.TextStyle(font: bold, fontSize: 14)),
              pw.Text('Rapport de progression',
                  style: const pw.TextStyle(
                      color: PdfColors.grey600, fontSize: 11)),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(s.fullName,
                  style: pw.TextStyle(font: bold, fontSize: 13)),
              if (s.className != null)
                pw.Text(s.className!,
                    style: const pw.TextStyle(fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildClassHeader(
      String cls, String school, String period, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            bottom: pw.BorderSide(color: PdfColors.indigo700, width: 2)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(school,
              style: pw.TextStyle(font: bold, fontSize: 14)),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('Classe: $cls',
                  style: pw.TextStyle(font: bold, fontSize: 13)),
              pw.Text('Période: $period',
                  style: const pw.TextStyle(fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context ctx) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
            top: pw.BorderSide(color: PdfColors.grey300, width: 0.5)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text('ProfExcellent',
              style: const pw.TextStyle(
                  color: PdfColors.indigo700, fontSize: 10)),
          pw.Text('Page ${ctx.pageNumber} / ${ctx.pagesCount}',
              style: const pw.TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  static pw.Widget _sectionTitle(String title, pw.Font bold) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: const pw.BoxDecoration(
        color: PdfColors.indigo50,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Text(title,
          style: pw.TextStyle(
              font: bold, fontSize: 13, color: PdfColors.indigo800)),
    );
  }

  static pw.Widget _gradesTable(
      List<Map<String, dynamic>> grades, pw.Font font, pw.Font bold) {
    if (grades.isEmpty) {
      return pw.Text('Aucune note disponible.',
          style: const pw.TextStyle(color: PdfColors.grey));
    }
    return pw.TableHelper.fromTextArray(
      headers: ['Matière', 'Note', 'Coefficient', 'Mention'],
      data: grades
          .map((g) => [
                g['subject'] ?? '',
                g['grade']?.toString() ?? '—',
                g['coefficient']?.toString() ?? '1',
                _gradeMention(g['grade']),
              ])
          .toList(),
      headerStyle: pw.TextStyle(font: bold, color: PdfColors.white),
      headerDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo700),
      rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
      oddRowDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo50),
    );
  }

  static pw.Widget _attendanceTable(
      List<Map<String, dynamic>> att, pw.Font font, pw.Font bold) {
    if (att.isEmpty) {
      return pw.Text('Aucune donnée de présence.',
          style: const pw.TextStyle(color: PdfColors.grey));
    }
    return pw.TableHelper.fromTextArray(
      headers: ['Mois', 'Présent', 'Absent', 'Retard', 'Taux'],
      data: att
          .map((a) => [
                a['month'] ?? '',
                a['present']?.toString() ?? '0',
                a['absent']?.toString() ?? '0',
                a['late']?.toString() ?? '0',
                '${a['rate'] ?? 0}%',
              ])
          .toList(),
      headerStyle: pw.TextStyle(font: bold, color: PdfColors.white),
      headerDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo700),
      oddRowDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo50),
    );
  }

  static pw.Widget _studentsTable(
      List<Map<String, dynamic>> students, pw.Font font, pw.Font bold) {
    return pw.TableHelper.fromTextArray(
      headers: ['Nom', 'Moyenne', 'Présences', 'Statut'],
      data: students
          .map((s) => [
                s['name'] ?? '',
                s['average']?.toString() ?? '—',
                '${s['presence_rate'] ?? 0}%',
                s['status'] ?? '',
              ])
          .toList(),
      headerStyle: pw.TextStyle(font: bold, color: PdfColors.white),
      headerDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo700),
      oddRowDecoration:
          const pw.BoxDecoration(color: PdfColors.indigo50),
    );
  }

  static pw.Widget _statsRow(
      Map<String, dynamic> stats, pw.Font font, pw.Font bold) {
    final items = [
      ('Élèves total', '${stats['total_students'] ?? 0}'),
      ('Moy. classe', '${stats['class_average'] ?? '—'}'),
      ('Taux présence', '${stats['attendance_rate'] ?? 0}%'),
      ('Taux réussite', '${stats['pass_rate'] ?? 0}%'),
    ];
    return pw.Row(
      children: items.map((item) {
        return pw.Expanded(
          child: pw.Container(
            margin: const pw.EdgeInsets.only(right: 8),
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.indigo700,
              borderRadius:
                  const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(item.$2,
                    style: pw.TextStyle(
                        font: bold,
                        fontSize: 20,
                        color: PdfColors.white)),
                pw.SizedBox(height: 4),
                pw.Text(item.$1,
                    style: const pw.TextStyle(
                        fontSize: 9, color: PdfColors.indigo100),
                    textAlign: pw.TextAlign.center),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  static String _gradeMention(dynamic grade) {
    if (grade == null) return '—';
    final v = (grade as num).toDouble();
    if (v >= 16) return 'Très bien';
    if (v >= 14) return 'Bien';
    if (v >= 12) return 'Assez bien';
    if (v >= 10) return 'Passable';
    return 'Insuffisant';
  }
}
