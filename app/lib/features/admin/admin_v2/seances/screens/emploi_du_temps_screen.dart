import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/seances_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';
import 'package:profexcellent/locator.dart';

// ---------------------------------------------------------------------------
// Subject palette (grid, chips, PDF, teacher cards)
// ---------------------------------------------------------------------------

class _SubjectPalette {
  const _SubjectPalette(this.bg, this.fg, this.pdfBg, this.pdfFg);
  final Color bg;
  final Color fg;
  final PdfColor pdfBg;
  final PdfColor pdfFg;
}

_SubjectPalette _paletteForSubject(String? rawName) {
  final n = (rawName ?? '').toLowerCase();
  if (n.contains('math') || n.contains('رياض')) {
    return const _SubjectPalette(
      Color(0xFFDBEAFE),
      Color(0xFF1E40AF),
      PdfColor.fromInt(0xFFDBEAFE),
      PdfColor.fromInt(0xFF1E40AF),
    );
  }
  if (n.contains('franç') || n.contains('franc') || n.contains('فرنس')) {
    return const _SubjectPalette(
      Color(0xFFFFE4E6),
      Color(0xFFBE123C),
      PdfColor.fromInt(0xFFFFE4E6),
      PdfColor.fromInt(0xFFBE123C),
    );
  }
  if (n.contains('svt') ||
      n.contains('bio') ||
      n.contains('science') ||
      n.contains('علوم')) {
    return const _SubjectPalette(
      Color(0xFFFEF9C3),
      Color(0xFF854D0E),
      PdfColor.fromInt(0xFFFEF9C3),
      PdfColor.fromInt(0xFF854D0E),
    );
  }
  if (n.contains('phys') || n.contains('chim')) {
    return const _SubjectPalette(
      Color(0xFFD1FAE5),
      Color(0xFF065F46),
      PdfColor.fromInt(0xFFD1FAE5),
      PdfColor.fromInt(0xFF065F46),
    );
  }
  if (n.contains('anglais') || n.contains('english') || n.contains('إنجليز')) {
    return const _SubjectPalette(
      Color(0xFFEDE9FE),
      Color(0xFF6D28D9),
      PdfColor.fromInt(0xFFEDE9FE),
      PdfColor.fromInt(0xFF6D28D9),
    );
  }
  if (n.contains('écon') || n.contains('econ')) {
    return const _SubjectPalette(
      Color(0xFFFEF3C7),
      Color(0xFF92400E),
      PdfColor.fromInt(0xFFFEF3C7),
      PdfColor.fromInt(0xFF92400E),
    );
  }
  return const _SubjectPalette(
    Color(0xFFF3F4F6),
    Color(0xFF374151),
    PdfColor.fromInt(0xFFF3F4F6),
    PdfColor.fromInt(0xFF374151),
  );
}

// ---------------------------------------------------------------------------
// Parsed seance row
// ---------------------------------------------------------------------------

class _SeanceRow {
  _SeanceRow({
    required this.id,
    required this.date,
    required this.heureDebut,
    required this.heureFin,
    required this.matiereId,
    required this.matiereNom,
    required this.enseignantId,
    required this.enseignantNom,
    required this.groupeId,
    required this.groupeNom,
    required this.type,
    required this.lieu,
    required this.statut,
    required this.satisfait,
    required this.payee,
    required this.validee,
  });

  final int id;
  final DateTime date;
  final String heureDebut;
  final String heureFin;
  final int matiereId;
  final String matiereNom;
  final int enseignantId;
  final String enseignantNom;
  final int groupeId;
  final String groupeNom;
  final String type;
  final String lieu;
  final String statut;
  final bool satisfait;
  final bool payee;
  final bool validee;

  int get gridColumn {
    final w = date.weekday;
    return w == DateTime.sunday ? 0 : w;
  }

  _SubjectPalette get palette => _paletteForSubject(matiereNom);

  Duration get duration {
    final a = _timeToMinutes(heureDebut);
    final b = _timeToMinutes(heureFin);
    return Duration(minutes: (b - a).clamp(0, 24 * 60));
  }

  static String _normTime(dynamic v) {
    final s = '$v';
    return s.length >= 5 ? s.substring(0, 5) : s;
  }

  static _SeanceRow? fromMap(
    Map<String, dynamic> m,
    Map<int, String> enseignantNames,
  ) {
    final id = (m['id'] as num?)?.toInt();
    if (id == null) return null;
    final d = DateTime.tryParse('${m['date']}');
    if (d == null) return null;
    final eid = (m['enseignant_id'] as num?)?.toInt() ?? 0;
    final name = '${m['enseignant_nom'] ?? ''}'.trim();
    final ensName = name.isNotEmpty ? name : (enseignantNames[eid] ?? '$eid');
    return _SeanceRow(
      id: id,
      date: DateTime(d.year, d.month, d.day),
      heureDebut: _normTime(m['heure_debut']),
      heureFin: _normTime(m['heure_fin']),
      matiereId: (m['matiere_id'] as num?)?.toInt() ?? 0,
      matiereNom: '${m['matiere_nom'] ?? ''}',
      enseignantId: eid,
      enseignantNom: ensName,
      groupeId: (m['groupe_id'] as num?)?.toInt() ?? 0,
      groupeNom: '${m['groupe_nom'] ?? ''}',
      type: '${m['type'] ?? 'groupe'}',
      lieu: '${m['lieu_ou_lien'] ?? ''}',
      statut: '${m['statut'] ?? 'programmee'}',
      satisfait: m['satisfait'] == true || m['satisfait'] == 1,
      payee: m['payee'] == true || m['payee'] == 1,
      validee: m['validee'] == true || m['validee'] == 1,
    );
  }

  Map<String, dynamic> toUpdatePayload() {
    return {
      'groupe_id': groupeId,
      'enseignant_id': enseignantId,
      'matiere_id': matiereId,
      'date': DateFormat('yyyy-MM-dd').format(date),
      'heure_debut': heureDebut,
      'heure_fin': heureFin,
      'type': type,
      'lieu_ou_lien': lieu,
      'statut': statut,
      'satisfait': satisfait,
      'payee': payee,
      'validee': validee,
    };
  }
}

bool _timeRangesOverlap(String a0, String a1, String b0, String b1) {
  final as = _timeToMinutes(a0);
  final ae = _timeToMinutes(a1);
  final bs = _timeToMinutes(b0);
  final be = _timeToMinutes(b1);
  return as < be && bs < ae;
}

int _timeToMinutes(String t) {
  final p = t.split(':');
  final h = int.tryParse(p.isNotEmpty ? p[0] : '0') ?? 0;
  final m = p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0;
  return h * 60 + m;
}

String _timetableDayColumnLabel(int col) {
  const keys = [
    'timetable.days.sunday',
    'timetable.days.monday',
    'timetable.days.tuesday',
    'timetable.days.wednesday',
    'timetable.days.thursday',
    'timetable.days.friday',
    'timetable.days.saturday',
  ];
  return keys[col].tr();
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

class EmploiDuTempsScreen extends StatefulWidget {
  const EmploiDuTempsScreen({super.key});

  @override
  State<EmploiDuTempsScreen> createState() => _EmploiDuTempsScreenState();
}

class _EmploiDuTempsScreenState extends State<EmploiDuTempsScreen> {
  static const int _gridStartHour = 8;
  static const int _gridEndHour = 21;
  static const double _rowH = 64;
  static const double _timeColW = 80;

  final _repo = locator<SeancesV2Repository>();
  final _groupesRepo = GroupesV2Repository();
  final _ensRepo = EnseignantsV2Repository();
  final _api = locator<ProfSchoolApiClient>();

  bool _loading = true;
  bool _pdfBusy = false;
  String? _error;
  int _weekOffset = 0;

  List<_SeanceRow> _all = [];
  List<Map<String, dynamic>> _groupes = [];
  List<Map<String, dynamic>> _enseignants = [];
  List<Map<String, dynamic>> _matieres = [];
  Map<int, String> _enseignantNames = {};

  int? _filterEnseignantId;
  int? _filterMatiereId;
  final Set<int> _deselectedMatiereIds = {};

  int? _hoverEmptyCol;
  int? _hoverEmptyRow;

  DateTime get _monday {
    final base = DateTime.now().add(Duration(days: _weekOffset * 7));
    final d = DateTime(base.year, base.month, base.day);
    return d.subtract(Duration(days: d.weekday - DateTime.monday));
  }

  DateTime _dateForGridColumn(int col) {
    if (col == 0) return _monday.add(const Duration(days: 6));
    return _monday.add(Duration(days: col - 1));
  }

  List<_SeanceRow> get _filtered {
    return _all.where((r) {
      if (_filterEnseignantId != null &&
          r.enseignantId != _filterEnseignantId) {
        return false;
      }
      if (_filterMatiereId != null && r.matiereId != _filterMatiereId) {
        return false;
      }
      if (_deselectedMatiereIds.isNotEmpty &&
          _deselectedMatiereIds.contains(r.matiereId)) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await Future.wait([_loadRefs(), _loadGroupes()]);
    await _load();
  }

  Future<void> _loadGroupes() async {
    try {
      final g = await _groupesRepo.list(query: {'per_page': 200, 'page': 1});
      final raw = g['data'];
      final list = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      if (mounted) setState(() => _groupes = list);
    } catch (_) {}
  }

  Future<void> _loadRefs() async {
    try {
      final ens = await _ensRepo.list(query: {'per_page': 400});
      final ensList = parseProfSchoolDataList(ens) ?? [];
      final names = <int, String>{};
      for (final e in ensList) {
        final id = (e['id'] as num?)?.toInt();
        if (id == null) continue;
        names[id] = '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'.trim();
      }
      final matRes = await _api.get('/v2/matieres');
      final matMap = Map<String, dynamic>.from(matRes.data as Map);
      final matList = parseProfSchoolDataList(matMap, 'matieres') ??
          parseProfSchoolDataList(matMap) ??
          [];
      if (mounted) {
        setState(() {
          _enseignants = ensList;
          _enseignantNames = names;
          _matieres = matList;
        });
      }
    } catch (_) {}
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final semaine = DateFormat('yyyy-MM-dd').format(_monday);
      final query = <String, dynamic>{'semaine': semaine};
      final data = await _repo.planning(query: query);
      final inner = data['data'];
      List raw = const [];
      if (inner is Map && inner['items'] is List) {
        raw = inner['items'] as List;
      } else if (inner is List) {
        raw = inner;
      }
      final rows = <_SeanceRow>[];
      for (final e in raw) {
        if (e is! Map) continue;
        final row = _SeanceRow.fromMap(
          Map<String, dynamic>.from(e),
          _enseignantNames,
        );
        if (row != null) rows.add(row);
      }
      if (mounted) setState(() => _all = rows);
    } catch (_) {
      if (mounted) setState(() => _error = 'app.error.server');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _deleteAllVisible() async {
    final targets = _filtered.map((e) => e.id).toList();
    if (targets.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('timetable.delete_all'.tr()),
        content: Text('timetable.delete_all_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('app.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444)),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('app.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      for (final id in targets) {
        await _repo.delete('$id');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.done'.tr())),
        );
        await _load();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  Future<void> _exportPdf() async {
    setState(() => _pdfBusy = true);
    try {
      final latin = await PdfGoogleFonts.poppinsRegular();
      final arabic = await PdfGoogleFonts.cairoRegular();
      final rows = _filtered;
      final doc = await _buildPdfDocument(
        rows: rows,
        latin: latin,
        arabic: arabic,
        monday: _monday,
      );
      await Printing.layoutPdf(
        onLayout: (_) async => doc.save(),
        name: 'emploi-du-temps.pdf',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _pdfBusy = false);
    }
  }

  Future<pw.Document> _buildPdfDocument({
    required List<_SeanceRow> rows,
    required pw.Font latin,
    required pw.Font arabic,
    required DateTime monday,
  }) async {
    final margin = 15.0 * PdfPageFormat.mm;
    final pageFormat = PdfPageFormat.a4.landscape.copyWith(
      marginLeft: margin,
      marginRight: margin,
      marginTop: margin,
      marginBottom: margin,
    );
    final today = DateFormat('dd/MM/yyyy').format(DateTime.now());
    final schoolName = 'app.name'.tr();
    final subtitle = 'timetable.pdf.centre_subtitle'.tr();
    final titleFr = 'timetable.pdf.title'.tr();
    final titleAr = 'timetable.pdf.title_ar'.tr();

    final dayCols =
        List.generate(7, (c) => _dateForGridColumnFromMonday(monday, c));

    pw.Widget cellFor(int col, int hour) {
      final day = dayCols[col];
      final sessions = rows.where((r) {
        if (r.date.year != day.year ||
            r.date.month != day.month ||
            r.date.day != day.day) {
          return false;
        }
        final sh = _timeToMinutes(r.heureDebut) ~/ 60;
        return sh == hour;
      }).toList();
      if (sessions.isEmpty) {
        return pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
          ),
        );
      }
      final r = sessions.first;
      final p = r.palette;
      return pw.Container(
        padding: const pw.EdgeInsets.all(4),
        decoration: pw.BoxDecoration(
          color: p.pdfBg,
          border: pw.Border.all(color: PdfColors.grey300, width: 0.5),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              r.matiereNom,
              style: pw.TextStyle(
                font: latin,
                fontSize: 8,
                fontWeight: pw.FontWeight.bold,
                color: p.pdfFg,
              ),
            ),
            pw.Text(
              r.enseignantNom,
              style: pw.TextStyle(
                  font: latin, fontSize: 7, color: PdfColors.grey700),
            ),
            pw.Text(
              '${r.heureDebut} – ${r.heureFin}',
              style: pw.TextStyle(
                  font: latin, fontSize: 6, color: PdfColors.grey600),
            ),
          ],
        ),
      );
    }

    final legendMats = <String, _SubjectPalette>{};
    for (final r in rows) {
      legendMats[r.matiereNom] = r.palette;
    }
    final legendKeys = legendMats.keys.toList()..sort();

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        theme: pw.ThemeData.withFont(
          base: latin,
          fontFallback: [arabic],
        ),
        build: (ctx) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    titleAr,
                    style: pw.TextStyle(
                        font: arabic,
                        fontSize: 14,
                        fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    titleFr,
                    style: pw.TextStyle(
                        font: latin,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    '${'timetable.pdf.date'.tr()}: $today',
                    style: pw.TextStyle(
                        font: latin, fontSize: 9, color: PdfColors.grey700),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    schoolName,
                    style: pw.TextStyle(
                        font: latin,
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    subtitle,
                    style: pw.TextStyle(
                        font: latin, fontSize: 9, color: PdfColors.grey700),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.5),
            children: [
              pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(
                      'timetable.hours.label'.tr(),
                      textAlign: pw.TextAlign.center,
                      style: pw.TextStyle(
                          font: latin,
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                  for (int c = 0; c < 7; c++)
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        _timetableDayColumnLabel(c),
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            font: latin,
                            fontSize: 8,
                            fontWeight: pw.FontWeight.bold),
                      ),
                    ),
                ],
              ),
              for (int h = _gridStartHour; h < _gridEndHour; h++)
                pw.TableRow(
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(4),
                      child: pw.Text(
                        '${h.toString().padLeft(2, '0')}:00',
                        style: pw.TextStyle(
                            font: latin, fontSize: 7, color: PdfColors.grey600),
                      ),
                    ),
                    for (int c = 0; c < 7; c++) cellFor(c, h),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Center(
            child: pw.Text(
              'timetable.pdf.legend'.tr(),
              style: pw.TextStyle(
                  font: latin, fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Wrap(
            alignment: pw.WrapAlignment.center,
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final name in legendKeys)
                pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  children: [
                    pw.Container(
                      width: 8,
                      height: 8,
                      decoration: pw.BoxDecoration(
                        color: legendMats[name]!.pdfBg,
                        shape: pw.BoxShape.circle,
                      ),
                    ),
                    pw.SizedBox(width: 4),
                    pw.Text(name,
                        style: pw.TextStyle(font: latin, fontSize: 8)),
                  ],
                ),
            ],
          ),
          pw.SizedBox(height: 24),
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration:
                const pw.BoxDecoration(color: PdfColor.fromInt(0xFF1E3A8A)),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'timetable.pdf.footer_phone'.tr(),
                  style: pw.TextStyle(
                      font: latin, fontSize: 9, color: PdfColors.white),
                ),
                pw.Text(
                  'timetable.pdf.footer_social'.tr(),
                  style: pw.TextStyle(
                      font: latin, fontSize: 9, color: PdfColors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return doc;
  }

  DateTime _dateForGridColumnFromMonday(DateTime monday, int col) {
    if (col == 0) return monday.add(const Duration(days: 6));
    return monday.add(Duration(days: col - 1));
  }

  void _openAddSheet({DateTime? prefillDate, int? prefillCol}) {
    DateTime? d = prefillDate;
    if (d == null && prefillCol != null) {
      d = _dateForGridColumn(prefillCol);
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _SeanceFormSheet(
        groupes: _groupes,
        enseignants: _enseignants,
        matieres: _matieres,
        initialDate: d,
        existing: _all,
        onSaved: () async {
          Navigator.pop(ctx);
          await _load();
        },
        repo: _repo,
        weekMonday: _monday,
      ),
    );
  }

  void _openDetailSheet(_SeanceRow row) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'timetable.session.detail_title'.tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(row.matiereNom, style: const TextStyle(fontSize: 16)),
                Text(row.enseignantNom,
                    style: const TextStyle(color: Color(0xFF6B7280))),
                Text(
                  '${row.heureDebut} – ${row.heureFin}',
                  style:
                      const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(ctx);
                          _openEditSheet(row);
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text('timetable.session.edit'.tr()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444)),
                        onPressed: () async {
                          Navigator.pop(ctx);
                          try {
                            await _repo.delete('${row.id}');
                            if (mounted) await _load();
                          } catch (_) {}
                        },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text('timetable.session.delete'.tr()),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openEditSheet(_SeanceRow row) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFFFFF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _SeanceFormSheet(
        groupes: _groupes,
        enseignants: _enseignants,
        matieres: _matieres,
        initialDate: row.date,
        existing: _all,
        editing: row,
        onSaved: () async {
          Navigator.pop(ctx);
          await _load();
        },
        repo: _repo,
        weekMonday: _monday,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final uniqueMatIds = filtered.map((e) => e.matiereId).toSet().toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Titre + fil d’Ariane : [AdminShellScreen] (barre du haut) — éviter la duplication.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminUiLayout.pageGutter,
            8,
            AdminUiLayout.pageGutter,
            0,
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _topBtn(
                icon: Icons.add,
                labelKey: 'timetable.add_session',
                bg: AdminUiColors.primary,
                onPressed: () => _openAddSheet(),
              ),
              _topBtn(
                icon: Icons.download_outlined,
                labelKey: 'timetable.download_pdf',
                bg: AdminUiColors.success,
                onPressed: _pdfBusy ? null : _exportPdf,
              ),
              _topBtn(
                icon: Icons.delete_outline,
                labelKey: 'timetable.delete_all',
                bg: AdminUiColors.error,
                onPressed: filtered.isEmpty ? null : _deleteAllVisible,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.all(AdminUiLayout.pageGutter),
                  child: ProfSkeletonLoader(variant: ProfSkeletonVariant.table),
                )
              : _error != null
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AdminUiLayout.pageGutter,
                        0,
                        AdminUiLayout.pageGutter,
                        24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filtersCard(),
                          const SizedBox(height: 24),
                          AdminErrorState(
                            title: 'app.error.generic'.tr(),
                            onRetry: _load,
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AdminUiLayout.pageGutter,
                        0,
                        AdminUiLayout.pageGutter,
                        24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _filtersCard(),
                          const SizedBox(height: 16),
                          _teacherSummaryRow(filtered),
                          const SizedBox(height: 24),
                          _gridSection(filtered, uniqueMatIds),
                          const SizedBox(height: 24),
                          _sessionsTable(filtered),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _topBtn({
    required IconData icon,
    required String labelKey,
    required Color bg,
    VoidCallback? onPressed,
  }) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(labelKey.tr()),
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: const Color(0xFFFFFFFF),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
        ),
      ),
    );
  }

  static const TextStyle _filterLabelStyle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AdminUiColors.textPrimary,
  );

  Widget _filtersCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      child: LayoutBuilder(
        builder: (ctx, c) {
          final wide = c.maxWidth > 900;

          Widget teacherField() {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('timetable.filter.teacher'.tr(), style: _filterLabelStyle),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  key: ValueKey('ft_$_filterEnseignantId'),
                  initialValue: _filterEnseignantId,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('timetable.filter.teacher_all'.tr()),
                    ),
                    for (final e in _enseignants)
                      if ((e['id'] as num?) != null)
                        DropdownMenuItem<int?>(
                          value: (e['id'] as num).toInt(),
                          child: Text(
                            '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'.trim(),
                          ),
                        ),
                  ],
                  onChanged: (v) => setState(() => _filterEnseignantId = v),
                ),
              ],
            );
          }

          Widget matiereField() {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('timetable.filter.matiere'.tr(), style: _filterLabelStyle),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  key: ValueKey('fm_$_filterMatiereId'),
                  initialValue: _filterMatiereId,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    DropdownMenuItem<int?>(
                      value: null,
                      child: Text('timetable.filter.matiere_all'.tr()),
                    ),
                    for (final m in _matieres)
                      if ((m['id'] as num?) != null)
                        DropdownMenuItem<int?>(
                          value: (m['id'] as num).toInt(),
                          child: Text('${m['nom'] ?? m['nom_fr'] ?? m['id']}'),
                        ),
                  ],
                  onChanged: (v) => setState(() => _filterMatiereId = v),
                ),
              ],
            );
          }

          Widget weekField() {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('timetable.filter.date'.tr(), style: _filterLabelStyle),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AdminUiRadius.md),
                    border: Border.all(color: AdminUiColors.border),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'timetable.week_prev'.tr(),
                        onPressed: () {
                          setState(() => _weekOffset--);
                          _load();
                        },
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Expanded(
                        child: Text(
                          'timetable.week_nav'.tr(namedArgs: {
                            'start': DateFormat.MMMd().format(_monday),
                            'end': DateFormat.MMMd().format(
                              _monday.add(const Duration(days: 6)),
                            ),
                          }),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'timetable.week_next'.tr(),
                        onPressed: () {
                          setState(() => _weekOffset++);
                          _load();
                        },
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          if (wide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: teacherField()),
                const SizedBox(width: 16),
                Expanded(child: matiereField()),
                const SizedBox(width: 16),
                Expanded(child: weekField()),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              teacherField(),
              const SizedBox(height: 16),
              matiereField(),
              const SizedBox(height: 16),
              weekField(),
            ],
          );
        },
      ),
    );
  }

  Widget _teacherSummaryRow(List<_SeanceRow> filtered) {
    final byTeacher = <int, List<_SeanceRow>>{};
    for (final r in filtered) {
      byTeacher.putIfAbsent(r.enseignantId, () => []).add(r);
    }
    final ids = byTeacher.keys.toList()..sort();
    if (ids.isEmpty) {
      return const SizedBox.shrink();
    }
    return SizedBox(
      height: 168,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: ids.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          final id = ids[i];
          final list = byTeacher[id]!;
          final totalMin =
              list.fold<int>(0, (a, b) => a + b.duration.inMinutes);
          final hours = totalMin / 60.0;
          final name = list.first.enseignantNom;
          final matNames = list.map((e) => e.matiereNom).toSet().toList()
            ..sort();
          return Container(
            constraints: const BoxConstraints(minWidth: 180),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.school_outlined,
                    color: Color(0xFF1E90FF), size: 28),
                const SizedBox(height: 8),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                ),
                const Spacer(),
                Text(
                  hours == 1
                      ? 'timetable.hours_unit_one'.tr()
                      : 'timetable.hours_unit'.tr(namedArgs: {
                          'n': hours == hours.roundToDouble()
                              ? '${hours.toInt()}'
                              : hours.toStringAsFixed(1),
                        }),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2563EB),
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final mn in matNames.take(4))
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _paletteForSubject(mn).bg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          mn,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _paletteForSubject(mn).fg,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _gridSection(List<_SeanceRow> filtered, List<int> uniqueMatIds) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'timetable.grid_title'.tr(),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111827),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                FilterChip(
                  label: Text('timetable.chip_filter_all'.tr()),
                  selected: _deselectedMatiereIds.isEmpty,
                  onSelected: (_) =>
                      setState(() => _deselectedMatiereIds.clear()),
                ),
                for (final mid in uniqueMatIds)
                  Builder(builder: (ctx) {
                    final name = filtered
                        .firstWhere((e) => e.matiereId == mid)
                        .matiereNom;
                    final pal = _paletteForSubject(name);
                    final sel = !_deselectedMatiereIds.contains(mid);
                    return FilterChip(
                      avatar: CircleAvatar(
                        radius: 6,
                        backgroundColor: pal.fg,
                        child: const SizedBox.shrink(),
                      ),
                      label: Text(name),
                      selected: sel,
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _deselectedMatiereIds.remove(mid);
                          } else {
                            _deselectedMatiereIds.add(mid);
                          }
                        });
                      },
                    );
                  }),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (ctx, c) {
            final dayColW = math.max(120.0, (c.maxWidth - _timeColW) / 7);
            final gridW = _timeColW + dayColW * 7;
            final gridH = (_gridEndHour - _gridStartHour) * _rowH;
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: gridW,
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Row(
                          children: [
                            SizedBox(
                              width: _timeColW,
                              child: Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  'timetable.hours.label'.tr(),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF374151),
                                  ),
                                ),
                              ),
                            ),
                            for (int col = 0; col < 7; col++)
                              SizedBox(
                                width: dayColW,
                                child: Center(
                                  child: Text(
                                    _timetableDayColumnLabel(col),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF374151),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const Divider(
                          height: 1, thickness: 2, color: Color(0xFFE5E7EB)),
                      SizedBox(
                        height: gridH,
                        child: Stack(
                          clipBehavior: Clip.hardEdge,
                          children: [
                            Positioned.fill(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: _timeColW,
                                    child: Column(
                                      children: [
                                        for (int h = _gridStartHour;
                                            h < _gridEndHour;
                                            h++)
                                          SizedBox(
                                            height: _rowH,
                                            child: Align(
                                              alignment: Alignment.centerRight,
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    right: 8),
                                                child: Text(
                                                  '${h.toString().padLeft(2, '0')}:00',
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    color: Color(0xFF9CA3AF),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  for (int col = 0; col < 7; col++)
                                    SizedBox(
                                      width: dayColW,
                                      height: gridH,
                                      child: Stack(
                                        children: [
                                          Column(
                                            children: [
                                              for (int h = _gridStartHour;
                                                  h < _gridEndHour;
                                                  h++)
                                                _emptyCell(
                                                  col: col,
                                                  hour: h,
                                                  dayColW: dayColW,
                                                ),
                                            ],
                                          ),
                                          ..._sessionStackChildren(
                                            col,
                                            dayColW,
                                            gridH,
                                            filtered,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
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
          },
        ),
      ],
    );
  }

  List<Widget> _sessionStackChildren(
    int col,
    double dayColW,
    double gridH,
    List<_SeanceRow> filtered,
  ) {
    final day = _dateForGridColumn(col);
    final daySessions = filtered
        .where((r) =>
            r.date.year == day.year &&
            r.date.month == day.month &&
            r.date.day == day.day)
        .toList();
    final out = <Widget>[];
    for (final r in daySessions) {
      final start = _timeToMinutes(r.heureDebut);
      final end = _timeToMinutes(r.heureFin);
      final gridStartMin = _gridStartHour * 60;
      final gridEndMin = _gridEndHour * 60;
      if (end <= gridStartMin || start >= gridEndMin) continue;
      final clampedStart = math.max(start, gridStartMin);
      final clampedEnd = math.min(end, gridEndMin);
      final top = (clampedStart - gridStartMin) / 60.0 * _rowH;
      final height = math.max(28.0, (clampedEnd - clampedStart) / 60.0 * _rowH);
      final pal = r.palette;
      out.add(
        Positioned(
          left: 4,
          right: 4,
          top: top,
          height: height,
          child: Material(
            color: const Color(0x00000000),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _openDetailSheet(r),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: pal.bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      r.matiereNom,
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.fg,
                      ),
                    ),
                    Text(
                      r.enseignantNom,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    Text(
                      '${r.heureDebut} – ${r.heureFin}',
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return out;
  }

  Widget _emptyCell({
    required int col,
    required int hour,
    required double dayColW,
  }) {
    final hovered = _hoverEmptyCol == col && _hoverEmptyRow == hour;
    return MouseRegion(
      onEnter: (_) => setState(() {
        _hoverEmptyCol = col;
        _hoverEmptyRow = hour;
      }),
      onExit: (_) => setState(() {
        _hoverEmptyCol = null;
        _hoverEmptyRow = null;
      }),
      child: GestureDetector(
        onTap: () => _openAddSheet(prefillCol: col),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: _rowH,
          decoration: BoxDecoration(
            color: hovered ? const Color(0xFFEEF2FF) : const Color(0xFFFFFFFF),
            border: Border(
              bottom: BorderSide(
                color:
                    hovered ? const Color(0xFF4F46E5) : const Color(0xFFF3F4F6),
                width: hovered ? 2 : 1,
              ),
            ),
          ),
          child: hovered
              ? const Center(child: Icon(Icons.add, color: Color(0xFF4F46E5)))
              : null,
        ),
      ),
    );
  }

  Widget _sessionsTable(List<_SeanceRow> filtered) {
    final sorted = [...filtered]..sort((a, b) {
        final c = a.date.compareTo(b.date);
        if (c != 0) return c;
        return a.heureDebut.compareTo(b.heureDebut);
      });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              'timetable.list.title'.tr(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: const BoxDecoration(
                color: Color(0xFF0D9488),
                shape: BoxShape.circle,
              ),
              child: Text(
                '${sorted.length}',
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (sorted.isEmpty)
          AdminEmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'timetable.list.title'.tr(),
            subtitle: 'timetable.list.empty_hint'.tr(),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE5E7EB)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor:
                      WidgetStateProperty.all(const Color(0xFFFFFFFF)),
                  dataRowMinHeight: 48,
                  headingTextStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF374151),
                  ),
                  columns: [
                    DataColumn(label: Text('timetable.session.day'.tr())),
                    DataColumn(label: Text('timetable.session.matiere'.tr())),
                    DataColumn(label: Text('timetable.session.teacher'.tr())),
                    DataColumn(label: Text('timetable.session.start'.tr())),
                    DataColumn(label: Text('timetable.session.end'.tr())),
                    DataColumn(label: Text('timetable.session.duration'.tr())),
                    DataColumn(label: Text('admin_ui.table.col_action'.tr())),
                  ],
                  rows: [
                    for (var i = 0; i < sorted.length; i++)
                      DataRow(
                        color: WidgetStateProperty.all(
                          i.isEven
                              ? const Color(0xFFFAFAFA)
                              : const Color(0xFFFFFFFF),
                        ),
                        cells: [
                          DataCell(Text(_dayNameForDate(sorted[i].date))),
                          DataCell(
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: sorted[i].palette.fg,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(child: Text(sorted[i].matiereNom)),
                              ],
                            ),
                          ),
                          DataCell(Text(sorted[i].enseignantNom)),
                          DataCell(Text(sorted[i].heureDebut)),
                          DataCell(Text(sorted[i].heureFin)),
                          DataCell(Text(_formatDuration(sorted[i].duration))),
                          DataCell(
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 20),
                                  onPressed: () => _openEditSheet(sorted[i]),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline,
                                      size: 20),
                                  color: const Color(0xFFEF4444),
                                  onPressed: () async {
                                    try {
                                      await _repo.delete('${sorted[i].id}');
                                      if (mounted) await _load();
                                    } catch (_) {}
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _dayNameForDate(DateTime d) {
    switch (d.weekday) {
      case DateTime.monday:
        return 'timetable.days.monday'.tr();
      case DateTime.tuesday:
        return 'timetable.days.tuesday'.tr();
      case DateTime.wednesday:
        return 'timetable.days.wednesday'.tr();
      case DateTime.thursday:
        return 'timetable.days.thursday'.tr();
      case DateTime.friday:
        return 'timetable.days.friday'.tr();
      case DateTime.saturday:
        return 'timetable.days.saturday'.tr();
      case DateTime.sunday:
      default:
        return 'timetable.days.sunday'.tr();
    }
  }

  String _formatDuration(Duration d) {
    final h = d.inMinutes / 60.0;
    if (h == 1) return 'timetable.hours_unit_one'.tr();
    return 'timetable.hours_unit'.tr(namedArgs: {
      'n': h == h.roundToDouble() ? '${h.toInt()}' : h.toStringAsFixed(1),
    });
  }
}

// ---------------------------------------------------------------------------
// Add / edit bottom sheet
// ---------------------------------------------------------------------------

class _SeanceFormSheet extends StatefulWidget {
  const _SeanceFormSheet({
    required this.groupes,
    required this.enseignants,
    required this.matieres,
    required this.existing,
    required this.onSaved,
    required this.repo,
    required this.weekMonday,
    this.initialDate,
    this.editing,
  });

  final List<Map<String, dynamic>> groupes;
  final List<Map<String, dynamic>> enseignants;
  final List<Map<String, dynamic>> matieres;
  final List<_SeanceRow> existing;
  final Future<void> Function() onSaved;
  final SeancesV2Repository repo;

  /// Monday of the week shown on the parent timetable (API `semaine`).
  final DateTime weekMonday;
  final DateTime? initialDate;
  final _SeanceRow? editing;

  @override
  State<_SeanceFormSheet> createState() => _SeanceFormSheetState();
}

class _SeanceFormSheetState extends State<_SeanceFormSheet> {
  late DateTime _date;
  late TimeOfDay _debut;
  late TimeOfDay _fin;
  int? _groupeId;
  int? _ensId;
  int? _matId;
  String _type = 'groupe';
  bool _saving = false;
  String? _warnTeacher;
  String? _warnSlot;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _date = e.date;
      final p0 = e.heureDebut.split(':');
      final p1 = e.heureFin.split(':');
      _debut = TimeOfDay(
        hour: int.tryParse(p0[0]) ?? 9,
        minute: p0.length > 1 ? int.tryParse(p0[1]) ?? 0 : 0,
      );
      _fin = TimeOfDay(
        hour: int.tryParse(p1[0]) ?? 10,
        minute: p1.length > 1 ? int.tryParse(p1[1]) ?? 0 : 0,
      );
      _groupeId = e.groupeId;
      _ensId = e.enseignantId;
      _matId = e.matiereId;
      _type = e.type;
    } else {
      _date = widget.initialDate ?? DateTime.now();
      _debut = const TimeOfDay(hour: 9, minute: 0);
      _fin = const TimeOfDay(hour: 10, minute: 0);
      if (widget.groupes.isNotEmpty) {
        _groupeId = (widget.groupes.first['id'] as num?)?.toInt();
      }
    }
    _recomputeWarnings();
  }

  @override
  void dispose() {
    super.dispose();
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  void _recomputeWarnings() {
    final hd = _fmt(_debut);
    final hf = _fmt(_fin);
    _warnTeacher = null;
    _warnSlot = null;
    final ds = DateFormat('yyyy-MM-dd').format(_date);
    if (_ensId != null) {
      for (final o in widget.existing) {
        if (widget.editing != null && o.id == widget.editing!.id) continue;
        if (o.enseignantId != _ensId) continue;
        if (DateFormat('yyyy-MM-dd').format(o.date) != ds) continue;
        if (_timeRangesOverlap(hd, hf, o.heureDebut, o.heureFin)) {
          _warnTeacher = 'timetable.conflict.teacher_busy'.tr();
          break;
        }
      }
    }
    var overlapCount = 0;
    for (final o in widget.existing) {
      if (widget.editing != null && o.id == widget.editing!.id) continue;
      if (DateFormat('yyyy-MM-dd').format(o.date) != ds) continue;
      if (_timeRangesOverlap(hd, hf, o.heureDebut, o.heureFin)) {
        overlapCount++;
      }
    }
    if (overlapCount >= 3) {
      _warnSlot = 'timetable.conflict.slot_full'.tr();
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 2, 12, 31),
      locale: Localizations.localeOf(context),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _date = DateTime(picked.year, picked.month, picked.day);
      _recomputeWarnings();
    });
  }

  Future<void> _save() async {
    if (_groupeId == null || _ensId == null || _matId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.validation'.tr())),
      );
      return;
    }
    if (_warnTeacher != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_warnTeacher!)),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final payload = {
        'groupe_id': _groupeId,
        'enseignant_id': _ensId,
        'matiere_id': _matId,
        'date': DateFormat('yyyy-MM-dd').format(_date),
        'heure_debut': _fmt(_debut),
        'heure_fin': _fmt(_fin),
        'type': _type,
        'lieu_ou_lien': '',
        'statut': widget.editing?.statut ?? 'programmee',
        'satisfait': widget.editing?.satisfait ?? false,
        'payee': widget.editing?.payee ?? false,
        'validee': widget.editing?.validee ?? false,
      };
      if (widget.editing != null) {
        await widget.repo.update('${widget.editing!.id}', payload);
      } else {
        await widget.repo.create(payload);
      }
      await widget.onSaved();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final t = await showTimePicker(
      context: context,
      initialTime: isStart ? _debut : _fin,
    );
    if (t == null || !mounted) return;
    setState(() {
      if (isStart) {
        _debut = t;
      } else {
        _fin = t;
      }
      _recomputeWarnings();
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final dur =
        _fin.hour * 60 + _fin.minute - (_debut.hour * 60 + _debut.minute);
    final localeTag = context.locale.toString();
    Widget timeCard({required bool isStart}) {
      final t = isStart ? _debut : _fin;
      return Material(
        color: AdminUiColors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: _saving ? null : () => _pickTime(isStart),
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 22,
                  color: AdminUiColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isStart
                            ? 'timetable.session.start'.tr()
                            : 'timetable.session.end'.tr(),
                        style: TextStyle(
                          fontSize: 12,
                          color: const Color(0xFF374151),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _fmt(t),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFF6B7280)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.editing == null
                  ? 'timetable.session.add_title'.tr()
                  : 'timetable.session.edit'.tr(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'timetable.session.form_subtitle'.tr(),
              style: const TextStyle(fontSize: 13, color: Color(0xFF4B5563)),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _saving ? null : _pickDate,
                    borderRadius: BorderRadius.circular(8),
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: '${'timetable.session.date'.tr()} *',
                        border: const OutlineInputBorder(),
                        suffixIcon: const Icon(Icons.calendar_month_outlined),
                      ),
                      child: Text(
                        DateFormat.yMMMEd(localeTag).format(_date),
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('type_$_type'),
                    initialValue: _type,
                    decoration: InputDecoration(
                      labelText: '${'timetable.session.course_type'.tr()} *',
                      border: const OutlineInputBorder(),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 'presentiel',
                        child: Text('timetable.type_presentiel'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'distance',
                        child: Text('timetable.type_distance'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'domicile',
                        child: Text('timetable.type_domicile'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'individuel',
                        child: Text('timetable.type_individuel'.tr()),
                      ),
                      DropdownMenuItem(
                        value: 'groupe',
                        child: Text('timetable.type_groupe'.tr()),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setState(() => _type = v ?? 'groupe'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('mat_$_matId'),
                    initialValue: _matId,
                    decoration: InputDecoration(
                      labelText: '${'timetable.session.matiere'.tr()} *',
                      border: const OutlineInputBorder(),
                    ),
                    isExpanded: true,
                    items: [
                      for (final m in widget.matieres)
                        if ((m['id'] as num?) != null)
                          DropdownMenuItem(
                            value: (m['id'] as num).toInt(),
                            child: Row(
                              children: [
                                Container(
                                  width: 10,
                                  height: 10,
                                  decoration: BoxDecoration(
                                    color: _paletteForSubject('${m['nom']}').fg,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${m['nom'] ?? m['nom_fr'] ?? m['id']}',
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ],
                    onChanged:
                        _saving ? null : (v) => setState(() => _matId = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('ens_$_ensId'),
                    initialValue: _ensId,
                    decoration: InputDecoration(
                      labelText: '${'timetable.session.teacher'.tr()} *',
                      border: const OutlineInputBorder(),
                    ),
                    isExpanded: true,
                    items: [
                      for (final e in widget.enseignants)
                        if ((e['id'] as num?) != null)
                          DropdownMenuItem(
                            value: (e['id'] as num).toInt(),
                            child: Text(
                              '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'.trim(),
                            ),
                          ),
                    ],
                    onChanged: _saving
                        ? null
                        : (v) => setState(() {
                              _ensId = v;
                              _recomputeWarnings();
                            }),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: timeCard(isStart: true)),
                const SizedBox(width: 12),
                Expanded(child: timeCard(isStart: false)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'timetable.duration_label'.tr(namedArgs: {
                'h': dur <= 0
                    ? '—'
                    : (dur / 60.0).toStringAsFixed(dur % 60 == 0 ? 0 : 1),
              }),
              style: const TextStyle(color: Color(0xFF4B5563), fontSize: 13),
            ),
            if (_warnTeacher != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _warnTeacher!,
                  style: const TextStyle(color: Color(0xFFDC2626)),
                ),
              ),
            if (_warnSlot != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  _warnSlot!,
                  style: const TextStyle(color: Color(0xFFD97706)),
                ),
              ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: Text('app.cancel'.tr()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(
                      widget.editing == null
                          ? 'timetable.session.add'.tr()
                          : 'app.save'.tr(),
                    ),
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
