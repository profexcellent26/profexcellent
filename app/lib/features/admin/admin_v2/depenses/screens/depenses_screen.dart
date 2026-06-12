import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/utils/export_file_handler.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/depenses_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/depenses_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';

// ─── Design tokens (reference screenshots) ───────────────────────────────────
const Color _kPrimaryBlue = Color(0xFF1E40AF);
const Color _kButtonBlue = Color(0xFF1E3A8A);
const Color _kBorder = Color(0xFFE5E7EB);
const Color _kTeal = Color(0xFF0EA5E9);
const Color _kLabelGray = Color(0xFF6B7280);
const Color _kEmptyGray = Color(0xFF9CA3AF);
const Color _kHoverBg = Color(0xFFF9FAFB);
const Color _kRowBorder = Color(0xFFF3F4F6);
const Color _kGreenBtn = Color(0xFF22C55E);

/// Ordre des 6 petites cartes (référence).
const List<String> _kSmallCardOrder = [
  'autre',
  'electricite',
  'internet',
  'frais_employes',
  'frais_enseignants',
  'loyer',
];

/// Ordre du menu « Type de dépense » (référence).
const List<String> _kFormCatOrder = [
  'loyer',
  'frais_enseignants',
  'frais_employes',
  'internet',
  'electricite',
  'autre',
];

class DepensesScreen extends StatefulWidget {
  const DepensesScreen({super.key});

  @override
  State<DepensesScreen> createState() => _DepensesScreenState();
}

class _DepensesScreenState extends State<DepensesScreen> {
  final _repo = DepensesV2Repository();
  final _montantCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  int _mois = DateTime.now().month;
  int _annee = DateTime.now().year;
  String _categorie = 'loyer';
  DateTime _dateSaisie = DateTime.now();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    _montantCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _load() {
    context
        .read<DepensesV2Provider>()
        .loadDashboard(mois: _mois, annee: _annee);
  }

  String _dh(num v) {
    final n = v.toDouble();
    final s =
        n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return 'DH $s';
  }

  double _toD(dynamic x) {
    if (x == null) return 0;
    if (x is num) return x.toDouble();
    return double.tryParse(x.toString()) ?? 0;
  }

  String _titreMoisAnnee(BuildContext context) {
    final d = DateTime(_annee, _mois);
    final locale = context.locale.toString();
    final s = DateFormat('MMMM yyyy', locale).format(d);
    if (s.isEmpty) return s;
    return '${s[0].toUpperCase()}${s.substring(1)}';
  }

  String _monthFull(BuildContext context, int m, int y) {
    final locale = context.locale.toString();
    return DateFormat('MMMM', locale).format(DateTime(y, m));
  }

  IconData _iconForCat(String c) {
    switch (c) {
      case 'loyer':
        return Icons.home_outlined;
      case 'frais_enseignants':
        return Icons.school_outlined;
      case 'frais_employes':
      case 'salaires':
        return Icons.groups_outlined;
      case 'internet':
        return Icons.wifi_outlined;
      case 'electricite':
        return Icons.bolt_outlined;
      default:
        return Icons.more_horiz;
    }
  }

  String _labelCat(String c) {
    final k = c == 'autre' ? 'autres' : c;
    return 'depenses.categories.$k'.tr();
  }

  String _displayCatLabel(String c) {
    if (c == 'salaires') return _labelCat('frais_employes');
    if (c == 'materiel') return _labelCat('autre');
    return _labelCat(c);
  }

  IconData _displayCatIcon(String c) {
    if (c == 'salaires') return _iconForCat('frais_employes');
    if (c == 'materiel') return _iconForCat('autre');
    return _iconForCat(c);
  }

  double _catAmount(Map<String, double> par, String key) {
    if (key == 'autre') {
      return par['autres'] ?? par['autre'] ?? 0;
    }
    return par[key] ?? 0;
  }

  Future<void> _submit() async {
    final raw = _montantCtrl.text.trim().replaceAll(',', '.');
    final montant = double.tryParse(raw);
    if (montant == null || montant <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('depenses.form.error_amount'.tr())),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final dt = _dateSaisie;
      await _repo.create({
        'categorie': _categorie,
        'montant': montant,
        'date':
            '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}',
        'description': _descCtrl.text.trim(),
        'recu_url': '',
      });
      if (!mounted) return;
      _montantCtrl.clear();
      _descCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('depenses.form.success'.tr())),
      );
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _supprimer(int id) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('app.confirm'.tr()),
            content: Text('depenses.delete_confirm'.tr()),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('app.cancel'.tr())),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('app.delete'.tr())),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await _repo.delete('$id');
      _load();
    } catch (_) {}
  }

  Future<void> _exportPdfServer() async {
    try {
      final file = await context.read<ExportV2Provider>().run(
            () => context.read<ExportV2Provider>().repo.getDepensesPdf(
              query: {'mois': _mois, 'annee': _annee},
            ),
          );
      await ExportFileHandler.saveOrShare(file);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  Future<void> _exportPdfClient(DepensesV2Provider prov) async {
    final doc = pw.Document();
    final title = '${'depenses.pdf.title'.tr()} — ${_titreMoisAnnee(context)}';
    final benef = prov.beneficeNet;
    final rev = prov.revenusMois;
    final dep = prov.totalDepenses;
    final par = prov.parCategorie;
    final items = prov.items;
    const catKeys = [
      'loyer',
      'electricite',
      'internet',
      'frais_employes',
      'frais_enseignants',
      'autres',
    ];

    doc.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(margin: pw.EdgeInsets.all(40)),
        build: (ctx) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              title,
              style: pw.TextStyle(fontSize: 18, color: PdfColors.indigo900),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
              'ProfExcellent — ${DateFormat.yMMMd(context.locale.toString()).format(DateTime.now())}'),
          pw.SizedBox(height: 16),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              _pdfBox('depenses.benefice_net'.tr(), _dh(benef)),
              _pdfBox('depenses.revenus_mois'.tr(), _dh(rev)),
              _pdfBox('depenses.total_depenses'.tr(), _dh(dep)),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'depenses.pdf.by_category'.tr(),
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Catégorie', 'DH', '%'],
            data: [
              for (final k in catKeys)
                [
                  k,
                  _dh(par[k] ?? 0),
                  dep > 0
                      ? '${(100 * (par[k] ?? 0) / dep).toStringAsFixed(1)}%'
                      : '0%',
                ],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'depenses.pdf.list_section'.tr(),
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Catégorie', 'Description', 'DH'],
            data: [
              for (final r in items)
                [
                  '${r['date'] ?? ''}',
                  '${r['categorie'] ?? ''}',
                  '${r['description'] ?? ''}',
                  _dh(_toD(r['montant'])),
                ],
            ],
          ),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (f) => doc.save());
  }

  pw.Widget _pdfBox(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration:
            pw.BoxDecoration(border: pw.Border.all(color: PdfColors.grey300)),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style:
                    const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
            pw.Text(value,
                style:
                    pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<DepensesV2Provider>();
    final par = prov.parCategorie;
    final points = prov.comparaison6Mois;
    final maxY = points.isEmpty
        ? 1.0
        : points
            .map((p) => _toD(p['total']))
            .fold<double>(0, math.max)
            .clamp(1.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TopBar(
          annee: _annee,
          mois: _mois,
          onAnnee: (y) {
            setState(() => _annee = y);
            _load();
          },
          onMois: (m) {
            setState(() => _mois = m);
            _load();
          },
          onPdf: () => _exportPdfClient(prov),
        ),
        Expanded(
          child: prov.loading && prov.dashboard == null
              ? const Center(
                  child: CircularProgressIndicator(color: _kPrimaryBlue))
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ThreeKpiRow(
                        benef: prov.beneficeNet,
                        rev: prov.revenusMois,
                        dep: prov.totalDepenses,
                        format: _dh,
                      ),
                      const SizedBox(height: 16),
                      LayoutBuilder(
                        builder: (context, c) {
                          final w = c.maxWidth;
                          final tileW = (w - 50) / 6;
                          return Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final k in _kSmallCardOrder)
                                SizedBox(
                                  width: tileW.clamp(120, 220),
                                  child: _SmallCategoryCard(
                                    label: _labelCat(k),
                                    value: _dh(_catAmount(par, k)),
                                    icon:
                                        _iconForCat(k == 'autre' ? 'autre' : k),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      LayoutBuilder(
                        builder: (context, c) {
                          final narrow = c.maxWidth < 900;
                          final list = _ListeCard(
                            titre:
                                '${'depenses.liste.title'.tr()} ${_titreMoisAnnee(context)}',
                            items: prov.items,
                            emptyText: 'depenses.liste.empty'.tr(),
                            labelCat: _displayCatLabel,
                            iconFor: _displayCatIcon,
                            formatDh: _dh,
                            montant: _toD,
                            onDelete: _supprimer,
                            onExportIcon: _exportPdfServer,
                          );
                          final form = _FormCard(
                            categorie: _categorie,
                            onCategorie: (v) => setState(() => _categorie = v),
                            montantCtrl: _montantCtrl,
                            descCtrl: _descCtrl,
                            date: _dateSaisie,
                            onDate: (d) => setState(() => _dateSaisie = d),
                            submitting: _submitting,
                            onSubmit: _submit,
                            iconFor: _iconForCat,
                            labelCat: _labelCat,
                          );
                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                list,
                                const SizedBox(height: 16),
                                form,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 60, child: list),
                              const SizedBox(width: 20),
                              Expanded(flex: 40, child: form),
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      _LineChartCard(
                        points: points,
                        maxY: maxY,
                        monthLabel: (m, y) => _monthFull(context, m, y),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.annee,
    required this.mois,
    required this.onAnnee,
    required this.onMois,
    required this.onPdf,
  });

  final int annee;
  final int mois;
  final ValueChanged<int> onAnnee;
  final ValueChanged<int> onMois;
  final VoidCallback onPdf;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          FilledButton.icon(
            onPressed: onPdf,
            icon: const Icon(Icons.download_outlined, size: 20),
            label: Text('depenses.pdf.download'.tr()),
            style: FilledButton.styleFrom(
              backgroundColor: _kGreenBtn,
              foregroundColor: const Color(0xFFFFFFFF),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
          ),
          const Spacer(),
          _YearMonthDropdown(
            value: annee,
            items: [for (var y = annee - 3; y <= annee + 1; y++) y],
            labelBuilder: (y) => '$y',
            onChanged: onAnnee,
          ),
          const SizedBox(width: 12),
          _YearMonthDropdown(
            value: mois,
            items: List.generate(12, (i) => i + 1),
            labelBuilder: (m) => DateFormat.MMMM(context.locale.toString())
                .format(DateTime(2020, m)),
            onChanged: onMois,
          ),
        ],
      ),
    );
  }
}

class _YearMonthDropdown extends StatelessWidget {
  const _YearMonthDropdown({
    required this.value,
    required this.items,
    required this.labelBuilder,
    required this.onChanged,
  });

  final int value;
  final List<int> items;
  final String Function(int) labelBuilder;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _kBorder),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          icon: const Icon(Icons.keyboard_arrow_down,
              color: Color(0xFF374151), size: 20),
          style: const TextStyle(fontSize: 14, color: Color(0xFF374151)),
          items: [
            for (final i in items)
              DropdownMenuItem(value: i, child: Text(labelBuilder(i))),
          ],
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ),
    );
  }
}

class _ThreeKpiRow extends StatelessWidget {
  const _ThreeKpiRow({
    required this.benef,
    required this.rev,
    required this.dep,
    required this.format,
  });

  final double benef;
  final double rev;
  final double dep;
  final String Function(num) format;

  @override
  Widget build(BuildContext context) {
    Widget card({
      required String labelKey,
      required double valueNum,
      required Widget iconBox,
    }) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              iconBox,
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      labelKey.tr(),
                      style: const TextStyle(fontSize: 13, color: _kLabelGray),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      format(valueNum),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: _kPrimaryBlue,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, c) {
        final row = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            card(
              labelKey: 'depenses.benefice_net',
              valueNum: benef,
              iconBox: _kpiIconBox(
                gradient: const LinearGradient(
                  colors: [Color(0xFF22C55E), Color(0xFF16A34A)],
                ),
                icon: Icons.calculate_outlined,
              ),
            ),
            const SizedBox(width: 12),
            card(
              labelKey: 'depenses.revenus_mois',
              valueNum: rev,
              iconBox: _kpiIconBox(
                gradient: const LinearGradient(
                  colors: [Color(0xFF3B82F6), Color(0xFF2563EB)],
                ),
                icon: Icons.trending_up,
              ),
            ),
            const SizedBox(width: 12),
            card(
              labelKey: 'depenses.total_depenses',
              valueNum: dep,
              iconBox: _kpiIconBox(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF87171), Color(0xFFEF4444)],
                ),
                icon: Icons.trending_down,
              ),
            ),
          ],
        );
        if (c.maxWidth < 900) {
          return Column(
            children: [
              _kpiCardVertical(
                'depenses.benefice_net',
                format(benef),
                _kpiIconBox(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF22C55E), Color(0xFF16A34A)]),
                  icon: Icons.calculate_outlined,
                ),
              ),
              const SizedBox(height: 10),
              _kpiCardVertical(
                'depenses.revenus_mois',
                format(rev),
                _kpiIconBox(
                  gradient: const LinearGradient(
                      colors: [Color(0xFF3B82F6), Color(0xFF2563EB)]),
                  icon: Icons.trending_up,
                ),
              ),
              const SizedBox(height: 10),
              _kpiCardVertical(
                'depenses.total_depenses',
                format(dep),
                _kpiIconBox(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFF87171), Color(0xFFEF4444)]),
                  icon: Icons.trending_down,
                ),
              ),
            ],
          );
        }
        return row;
      },
    );
  }

  static Widget _kpiCardVertical(
      String labelKey, String value, Widget iconBox) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          iconBox,
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(labelKey.tr(),
                    style: const TextStyle(fontSize: 13, color: _kLabelGray)),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: _kPrimaryBlue),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _kpiIconBox(
      {required Gradient gradient, required IconData icon}) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: gradient,
      ),
      child: Icon(icon, color: const Color(0xFFFFFFFF), size: 26),
    );
  }
}

class _SmallCategoryCard extends StatelessWidget {
  const _SmallCategoryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: _kPrimaryBlue),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: _kLabelGray),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: _kPrimaryBlue),
          ),
        ],
      ),
    );
  }
}

class _ListeCard extends StatefulWidget {
  const _ListeCard({
    required this.titre,
    required this.items,
    required this.emptyText,
    required this.labelCat,
    required this.iconFor,
    required this.formatDh,
    required this.montant,
    required this.onDelete,
    required this.onExportIcon,
  });

  final String titre;
  final List<Map<String, dynamic>> items;
  final String emptyText;
  final String Function(String) labelCat;
  final IconData Function(String) iconFor;
  final String Function(num) formatDh;
  final double Function(dynamic) montant;
  final void Function(int id) onDelete;
  final VoidCallback onExportIcon;

  @override
  State<_ListeCard> createState() => _ListeCardState();
}

class _ListeCardState extends State<_ListeCard> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        widget.titre,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: _kPrimaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'depenses.pdf.download'.tr(),
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: const Icon(Icons.bar_chart_outlined,
                          color: _kPrimaryBlue, size: 22),
                      onPressed: widget.onExportIcon,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (widget.items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  widget.emptyText,
                  style: const TextStyle(fontSize: 13, color: _kEmptyGray),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.items.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: _kRowBorder),
              itemBuilder: (context, i) {
                final row = widget.items[i];
                final id = (row['id'] as num?)?.toInt() ?? 0;
                final cat = '${row['categorie'] ?? ''}';
                final desc = '${row['description'] ?? ''}'.trim();
                final date = '${row['date'] ?? ''}';
                final hovered = _hover == i;
                return MouseRegion(
                  onEnter: (_) => setState(() => _hover = i),
                  onExit: (_) => setState(() => _hover = null),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    color: hovered ? _kHoverBg : const Color(0x00000000),
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    child: Row(
                      children: [
                        Icon(widget.iconFor(cat),
                            color: _kPrimaryBlue, size: 22),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 120,
                          child: Text(widget.labelCat(cat),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600)),
                        ),
                        Expanded(
                          child: Text(
                            desc.isEmpty ? '—' : desc,
                            style: const TextStyle(
                                color: _kLabelGray, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          widget.formatDh(widget.montant(row['montant'])),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _kPrimaryBlue),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 90,
                          child: Text(date,
                              style: const TextStyle(
                                  fontSize: 12, color: _kLabelGray)),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Color(0xFFEF4444)),
                          onPressed: id > 0 ? () => widget.onDelete(id) : null,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({
    required this.categorie,
    required this.onCategorie,
    required this.montantCtrl,
    required this.descCtrl,
    required this.date,
    required this.onDate,
    required this.submitting,
    required this.onSubmit,
    required this.iconFor,
    required this.labelCat,
  });

  final String categorie;
  final ValueChanged<String> onCategorie;
  final TextEditingController montantCtrl;
  final TextEditingController descCtrl;
  final DateTime date;
  final ValueChanged<DateTime> onDate;
  final bool submitting;
  final VoidCallback onSubmit;
  final IconData Function(String) iconFor;
  final String Function(String) labelCat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'depenses.form.title'.tr(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: _kPrimaryBlue,
            ),
          ),
          const SizedBox(height: 20),
          Align(
            alignment: Alignment.centerRight,
            child: Text('depenses.form.type'.tr(),
                style: const TextStyle(fontSize: 13, color: _kLabelGray)),
          ),
          const SizedBox(height: 6),
          _CategoryMenuButton(
            value: categorie,
            categories: _kFormCatOrder,
            iconFor: iconFor,
            labelCat: labelCat,
            onChanged: onCategorie,
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Text('depenses.form.montant'.tr(),
                style: const TextStyle(fontSize: 13, color: _kLabelGray)),
          ),
          const SizedBox(height: 6),
          _AmountStepperField(controller: montantCtrl),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('depenses.form.description'.tr(),
                style: const TextStyle(fontSize: 13, color: _kLabelGray)),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: 'depenses.form.description_hint'.tr(),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: _kBorder),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: Text('depenses.form.date'.tr(),
                style: const TextStyle(fontSize: 13, color: _kLabelGray)),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: date,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100),
              );
              if (d != null) onDate(d);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                border: Border.all(color: _kBorder),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 18, color: _kLabelGray),
                  const SizedBox(width: 8),
                  Text(
                      DateFormat.yMMMd(context.locale.toString()).format(date)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: FilledButton(
              onPressed: submitting ? null : onSubmit,
              style: FilledButton.styleFrom(
                backgroundColor: _kButtonBlue,
                foregroundColor: const Color(0xFFFFFFFF),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
                textStyle:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              child: submitting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFFFFFFF)),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('depenses.form.submit'.tr()),
                        const SizedBox(width: 6),
                        const Icon(Icons.add, size: 20),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryMenuButton extends StatefulWidget {
  const _CategoryMenuButton({
    required this.value,
    required this.categories,
    required this.iconFor,
    required this.labelCat,
    required this.onChanged,
  });

  final String value;
  final List<String> categories;
  final IconData Function(String) iconFor;
  final String Function(String) labelCat;
  final ValueChanged<String> onChanged;

  @override
  State<_CategoryMenuButton> createState() => _CategoryMenuButtonState();
}

class _CategoryMenuButtonState extends State<_CategoryMenuButton> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      onOpen: () => setState(() => _open = true),
      onClose: () => setState(() => _open = false),
      style: MenuStyle(
        backgroundColor: WidgetStateProperty.all(const Color(0xFFFFFFFF)),
        shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
        elevation: WidgetStateProperty.all(8),
      ),
      menuChildren: [
        for (final c in widget.categories)
          MenuItemButton(
            onPressed: () {
              widget.onChanged(c);
            },
            style: ButtonStyle(
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (widget.value == c) return _kTeal;
                return const Color(0x00000000);
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (widget.value == c) return const Color(0xFFFFFFFF);
                return const Color(0xFF374151);
              }),
            ),
            child: Row(
              children: [
                if (widget.value == c)
                  const Icon(Icons.check, size: 18, color: Color(0xFFFFFFFF))
                else
                  const SizedBox(width: 18),
                const SizedBox(width: 6),
                Icon(widget.iconFor(c),
                    size: 20,
                    color: widget.value == c
                        ? const Color(0xFFFFFFFF)
                        : _kPrimaryBlue),
                const SizedBox(width: 8),
                Text(widget.labelCat(c)),
              ],
            ),
          ),
      ],
      builder: (context, controller, child) {
        return InkWell(
          onTap: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              border: Border.all(
                  color: _open ? _kTeal : _kBorder, width: _open ? 2 : 1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(widget.iconFor(widget.value), color: _kPrimaryBlue),
                const SizedBox(width: 10),
                Expanded(child: Text(widget.labelCat(widget.value))),
                const Icon(Icons.keyboard_arrow_down, color: Color(0xFF374151)),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AmountStepperField extends StatefulWidget {
  const _AmountStepperField({required this.controller});

  final TextEditingController controller;

  @override
  State<_AmountStepperField> createState() => _AmountStepperFieldState();
}

class _AmountStepperFieldState extends State<_AmountStepperField> {
  void _step(double delta) {
    final raw = widget.controller.text.trim().replaceAll(',', '.');
    var v = double.tryParse(raw) ?? 0;
    v = (v + delta).clamp(0, 999999999);
    widget.controller.text =
        v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: _kBorder),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: () => _step(1),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.arrow_drop_up, size: 20),
                ),
              ),
              InkWell(
                onTap: () => _step(-1),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.arrow_drop_down, size: 20),
                ),
              ),
            ],
          ),
          Expanded(
            child: TextField(
              controller: widget.controller,
              textAlign: TextAlign.right,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
              ],
              decoration: InputDecoration(
                hintText: 'depenses.form.amount_placeholder'.tr(),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartCard extends StatelessWidget {
  const _LineChartCard({
    required this.points,
    required this.maxY,
    required this.monthLabel,
  });

  final List<Map<String, dynamic>> points;
  final double maxY;
  final String Function(int m, int y) monthLabel;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < points.length; i++) {
      final t = _toD(points[i]['total']);
      spots.add(FlSpot(i.toDouble(), t));
    }
    final bar = maxY <= 0 ? 1.0 : maxY * 1.1;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'depenses.chart.title'.tr(),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kPrimaryBlue,
                  ),
                ),
              ),
              const Icon(Icons.bar_chart_outlined, color: _kPrimaryBlue),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 250,
            child: spots.isEmpty
                ? Center(child: Text('depenses.chart.empty'.tr()))
                : LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: bar,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: true,
                        horizontalInterval: bar > 4 ? bar / 4 : 1,
                        verticalInterval: 1,
                        getDrawingHorizontalLine: (v) => FlLine(
                          color: _kBorder,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                        getDrawingVerticalLine: (v) => FlLine(
                          color: _kBorder,
                          strokeWidth: 1,
                          dashArray: [4, 4],
                        ),
                      ),
                      titlesData: FlTitlesData(
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            getTitlesWidget: (v, _) => Text(
                              v == v.roundToDouble()
                                  ? v.toInt().toString()
                                  : v.toStringAsFixed(0),
                              style: const TextStyle(
                                  fontSize: 10, color: _kLabelGray),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 32,
                            getTitlesWidget: (v, _) {
                              final i = v.toInt();
                              if (i < 0 || i >= points.length)
                                return const SizedBox.shrink();
                              final p = points[i];
                              final m = (p['mois'] as num?)?.toInt() ?? 1;
                              final y = (p['annee'] as num?)?.toInt() ?? 2026;
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  monthLabel(m, y),
                                  style: const TextStyle(
                                      fontSize: 10, color: _kLabelGray),
                                ),
                              );
                            },
                          ),
                        ),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                      ),
                      borderData: FlBorderData(show: false),
                      lineBarsData: [
                        LineChartBarData(
                          spots: spots,
                          isCurved: true,
                          color: _kTeal,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            color: _kTeal.withValues(alpha: 0.12),
                          ),
                        ),
                      ],
                      lineTouchData: LineTouchData(
                        enabled: true,
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => const Color(0xFF1F2937),
                          getTooltipItems: (touchedSpots) {
                            return [
                              for (final t in touchedSpots)
                                LineTooltipItem(
                                  'DH ${_toD(points[t.x.toInt()]['total']).toStringAsFixed(0)}',
                                  const TextStyle(
                                      color: Color(0xFFFFFFFF),
                                      fontWeight: FontWeight.bold),
                                ),
                            ];
                          },
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  double _toD(dynamic x) {
    if (x == null) return 0;
    if (x is num) return x.toDouble();
    return double.tryParse(x.toString()) ?? 0;
  }
}
