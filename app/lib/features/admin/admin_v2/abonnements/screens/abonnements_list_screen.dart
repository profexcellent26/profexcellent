import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/abonnements_scolaires_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/centre_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/abonnements_scolaires_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_list_export.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_export_dialog.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_title.dart';
import 'package:profexcellent/locator.dart';

/// Abonnements scolaires (frais × étudiant), aligné maquette EduSchoolConnect.
class AbonnementsListScreen extends StatefulWidget {
  const AbonnementsListScreen({super.key});

  @override
  State<AbonnementsListScreen> createState() => _AbonnementsListScreenState();
}

class _AbonnementsListScreenState extends State<AbonnementsListScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AbonnementsScolairesV2Provider>().load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  double _toD(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  String _money(dynamic v) {
    final n = _toD(v);
    final s =
        n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return 'MAD$s';
  }

  String _fmtDt(dynamic d) {
    if (d == null) return '';
    final s = d.toString();
    if (s.isEmpty) return '';
    return s.replaceFirst('T', ' ').split('.').first;
  }

  String _tarifLabel(String raw) {
    final s = raw.toLowerCase().trim();
    switch (s) {
      case 'mensuel':
        return 'admin_ui.abonnements.tarif_mensuel'.tr();
      case 'trimestriel':
        return 'admin_ui.abonnements.tarif_trimestriel'.tr();
      case 'annuel':
        return 'admin_ui.abonnements.tarif_annuel'.tr();
      default:
        return raw;
    }
  }

  Future<void> _openFormDialog({Map<String, dynamic>? initialRow}) async {
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _AddAbonnementDialog(initialRow: initialRow),
    );
    if (result == null || !mounted) return;
    await context.read<AbonnementsScolairesV2Provider>().refresh();
    if (!mounted) return;
    if (result == 'created') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.abonnements.create_ok'.tr())),
      );
    } else if (result == 'updated') {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.abonnements.update_ok'.tr())),
      );
    }
  }

  void _openExportDialog(AbonnementsScolairesV2Provider prov) {
    AdminExportDialog.show(
      context,
      titleKey: 'admin_ui.abonnements.export_title',
      fields: const [
        ExportField(labelKey: 'admin_ui.abonnements.export_id', key: 'id'),
        ExportField(labelKey: 'admin_ui.abonnements.export_nom', key: 'nom'),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_statut',
          key: 'statut',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_etudiant',
          key: 'etudiant',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_representant',
          key: 'representant',
        ),
        ExportField(
            labelKey: 'admin_ui.abonnements.export_frais', key: 'frais'),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_montant',
          key: 'montant',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_academic_year_key',
          key: 'annee_key',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_annee',
          key: 'annee',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_created',
          key: 'created',
        ),
        ExportField(
          labelKey: 'admin_ui.abonnements.export_updated',
          key: 'updated',
        ),
      ],
      onExportPdf: (keys) => _runExport(prov.items, keys, 'pdf'),
      onExportExcel: (keys) => _runExport(prov.items, keys, 'excel'),
      onExportCsv: (keys) => _runExport(prov.items, keys, 'csv'),
    );
  }

  Future<void> _runExport(
    List<Map<String, dynamic>> rows,
    Set<String> keys,
    String mode,
  ) async {
    if (keys.isEmpty || rows.isEmpty) return;
    String cell(Map<String, dynamic> row, String k) {
      switch (k) {
        case 'id':
          return '${row['id'] ?? ''}';
        case 'nom':
          return '${row['frais_nom'] ?? ''}';
        case 'statut':
          return '${row['statut'] ?? ''}';
        case 'etudiant':
          return '${row['etudiant_nom'] ?? ''}';
        case 'representant':
          return '${row['parent_nom'] ?? ''}';
        case 'frais':
          return '${row['frais_nom'] ?? ''}';
        case 'montant':
          return _money(row['total']);
        case 'annee_key':
          return '${row['annee_academique'] ?? ''}';
        case 'annee':
          return '${row['annee_academique'] ?? ''}';
        case 'created':
          return _fmtDt(row['created_at']);
        case 'updated':
          return _fmtDt(row['updated_at']);
        default:
          return '';
      }
    }

    final headers = <String>[];
    const labelKeys = <String, String>{
      'id': 'admin_ui.abonnements.export_id',
      'nom': 'admin_ui.abonnements.export_nom',
      'statut': 'admin_ui.abonnements.export_statut',
      'etudiant': 'admin_ui.abonnements.export_etudiant',
      'representant': 'admin_ui.abonnements.export_representant',
      'frais': 'admin_ui.abonnements.export_frais',
      'montant': 'admin_ui.abonnements.export_montant',
      'annee_key': 'admin_ui.abonnements.export_academic_year_key',
      'annee': 'admin_ui.abonnements.export_annee',
      'created': 'admin_ui.abonnements.export_created',
      'updated': 'admin_ui.abonnements.export_updated',
    };
    final keyOrder = labelKeys.keys.toList();
    for (final k in keyOrder) {
      if (keys.contains(k)) {
        headers.add(labelKeys[k]!.tr());
      }
    }
    final data = <List<String>>[];
    for (final row in rows) {
      final line = <String>[];
      for (final k in keyOrder) {
        if (keys.contains(k)) line.add(cell(row, k));
      }
      data.add(line);
    }
    final title = 'admin_ui.abonnements.title'.tr();
    try {
      if (mode == 'pdf') {
        await ReferentielListExport.sharePdf(
          title: title,
          headers: headers,
          rows: data,
          filename: 'abonnements.pdf',
        );
      } else if (mode == 'csv') {
        await ReferentielListExport.shareCsv(
          headers: headers,
          rows: data,
          filename: 'abonnements.csv',
        );
      } else {
        await ReferentielListExport.shareExcel(
          headers: headers,
          rows: data,
          filename: 'abonnements.xlsx',
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  Future<void> _openTrashDialog() async {
    List<Map<String, dynamic>> trash = [];
    try {
      final data = await locator<AbonnementsScolairesV2Repository>().trash();
      final inner = data['data'];
      final raw = inner is Map ? inner['items'] : null;
      trash = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.abonnements.trash_title'.tr()),
        content: SizedBox(
          width: 520,
          child: trash.isEmpty
              ? Text('admin_ui.abonnements.trash_empty'.tr())
              : SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(),
                      1: FlexColumnWidth(),
                      2: FixedColumnWidth(88),
                    },
                    children: [
                      for (final row in trash)
                        TableRow(
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${row['frais_nom'] ?? ''}'),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(8),
                              child: Text('${row['etudiant_nom'] ?? ''}'),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: TextButton(
                                onPressed: () async {
                                  final id = _toInt(row['id']);
                                  try {
                                    await locator<
                                            AbonnementsScolairesV2Repository>()
                                        .restore(id);
                                    if (ctx.mounted) Navigator.pop(ctx);
                                    if (mounted) {
                                      await context
                                          .read<
                                              AbonnementsScolairesV2Provider>()
                                          .refresh();
                                    }
                                  } catch (_) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'app.error.server'.tr(),
                                          ),
                                        ),
                                      );
                                    }
                                  }
                                },
                                child: Text(
                                  'admin_ui.abonnements.restore'.tr(),
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _showStatutFilterMenu(BuildContext anchor) async {
    final prov = context.read<AbonnementsScolairesV2Provider>();
    final box = anchor.findRenderObject() as RenderBox?;
    final overlay =
        Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;
    final rel = RelativeRect.fromRect(
      Rect.fromPoints(
        box.localToGlobal(Offset.zero),
        box.localToGlobal(Offset(box.size.width, box.size.height)),
      ),
      Offset.zero & overlay.size,
    );
    final v = await showMenu<String>(
      context: context,
      position: rel,
      items: [
        PopupMenuItem(value: '', child: Text('admin_ui.filters.all'.tr())),
        PopupMenuItem(
          value: 'actif',
          child: Text('admin_ui.status.actif'.tr()),
        ),
        PopupMenuItem(
          value: 'suspendu',
          child: Text('admin_ui.status.suspendu'.tr()),
        ),
        PopupMenuItem(
          value: 'expire',
          child: Text('admin_ui.status.expire'.tr()),
        ),
        PopupMenuItem(
          value: 'brouillon',
          child: Text('admin_ui.status.brouillon'.tr()),
        ),
      ],
    );
    if (v != null && mounted) {
      prov.setStatutFilter(v);
    }
  }

  Future<void> _confirmDelete(int id) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('app.confirm'.tr()),
            content: Text('admin_ui.abonnements.delete_confirm'.tr()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('app.cancel'.tr()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('app.delete'.tr()),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await locator<AbonnementsScolairesV2Repository>().delete(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.abonnements.delete_ok'.tr())),
        );
        await context.read<AbonnementsScolairesV2Provider>().refresh();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AbonnementsScolairesV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageTitle(
          icon: Icons.subscriptions_outlined,
          titleKey: 'admin_ui.abonnements.title',
          breadcrumbs: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.abonnements.bc_payment'),
            AdminBreadcrumbItem(labelKey: 'admin_ui.abonnements.title'),
          ],
          actions: [
            FilledButton.icon(
              onPressed: prov.loading ? null : () => _openFormDialog(),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.abonnements.add'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.primary,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
            OutlinedButton.icon(
              onPressed: prov.loading ? null : () => _openExportDialog(prov),
              icon: const Icon(Icons.description_outlined, size: 18),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('admin_ui.abonnements.export'.tr()),
                  const Icon(Icons.arrow_drop_down, size: 22),
                ],
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AdminUiColors.textPrimary,
                side: const BorderSide(color: AdminUiColors.border),
              ),
            ),
            FilledButton.icon(
              onPressed: _openTrashDialog,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: Text('admin_ui.abonnements.deleted_records'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.error,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : Material(
                    elevation: 0,
                    color: AdminUiColors.bgCard,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: const BorderSide(color: AdminUiColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'admin_ui.abonnements.list_card_title'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Builder(
                                builder: (ctx) => OutlinedButton.icon(
                                  onPressed: () => _showStatutFilterMenu(ctx),
                                  icon: const Icon(Icons.filter_list, size: 18),
                                  label: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text('admin_ui.abonnements.filter'.tr()),
                                      const Icon(Icons.arrow_drop_down,
                                          size: 22),
                                    ],
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AdminUiColors.textPrimary,
                                    side: const BorderSide(
                                      color: AdminUiColors.border,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: TextField(
                            controller: _search,
                            decoration: InputDecoration(
                              hintText: 'admin_ui.abonnements.search_hint'.tr(),
                              isDense: true,
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                size: 20,
                              ),
                            ),
                            onSubmitted: (t) => prov.setSearch(t.trim()),
                          ),
                        ),
                        Expanded(
                          child: prov.items.isEmpty && !prov.loading
                              ? Center(
                                  child: Text(
                                    'admin_ui.abonnements.empty'.tr(),
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: AdminUiColors.textSecondary,
                                    ),
                                  ),
                                )
                              : AdminDataTable(
                                  columns: [
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_frais',
                                      width: 160,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['frais_nom'] ?? ''}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_etudiant',
                                      width: 160,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['etudiant_nom'] ?? ''}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_parent',
                                      width: 140,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['parent_nom'] ?? ''}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_annee',
                                      width: 120,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['annee_academique'] ?? ''}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_tarif',
                                      width: 120,
                                      cellBuilder: (_, row, __) => Text(
                                        _tarifLabel(
                                          '${row['tarification'] ?? ''}',
                                        ),
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_statut',
                                      width: 120,
                                      cellBuilder: (_, row, __) =>
                                          AdminStatusBadge(
                                        status: '${row['statut'] ?? ''}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.abonnements.col_action',
                                      width: 100,
                                      cellBuilder: (_, row, __) {
                                        final id = _toInt(row['id']);
                                        return AdminTableIconActions(
                                          onEdit: id > 0
                                              ? () => _openFormDialog(
                                                    initialRow: Map<String,
                                                        dynamic>.from(
                                                      row,
                                                    ),
                                                  )
                                              : null,
                                          onDelete: id > 0
                                              ? () => _confirmDelete(id)
                                              : null,
                                        );
                                      },
                                    ),
                                  ],
                                  rows: prov.items,
                                  onPageChanged: null,
                                ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Calcule sous-total / taxe / remise / total (identique au contrôleur PHP).
Map<String, double> _computeTotals(
  double base,
  bool taxPct,
  double taxVal,
  bool remPct,
  double remVal,
) {
  double r2(double x) => (x * 100).round() / 100.0;
  final montantTaxe = taxPct ? r2(base * taxVal / 100.0) : r2(taxVal);
  final montantRemise = remPct ? r2(base * remVal / 100.0) : r2(remVal);
  final total = r2(base + montantTaxe - montantRemise);
  return {
    'sous_total': r2(base),
    'montant_taxe': montantTaxe,
    'montant_remise': montantRemise,
    'total': total,
  };
}

class _AddAbonnementDialog extends StatefulWidget {
  const _AddAbonnementDialog({this.initialRow});

  /// Ligne liste API (avec taxe/remise) pour édition ; `null` = création.
  final Map<String, dynamic>? initialRow;

  @override
  State<_AddAbonnementDialog> createState() => _AddAbonnementDialogState();
}

class _AddAbonnementDialogState extends State<_AddAbonnementDialog> {
  final _repo = AbonnementsScolairesV2Repository();
  final _packsRepo = PackV2Repository();
  final _etuRepo = EtudiantsV2Repository();
  final _centreRepo = CentreV2Repository();

  final _taxVal = TextEditingController(text: '0.00');
  final _remVal = TextEditingController(text: '0.00');
  final _remarque = TextEditingController();

  List<Map<String, dynamic>> _packs = [];
  List<Map<String, dynamic>> _etudiants = [];
  String _anneeBadge = '';

  int? _packId;
  int? _etudiantId;
  String _tarif = 'mensuel';
  String _statut = 'actif';

  bool _taxPct = true;
  bool _remPct = true;

  bool _loading = true;
  bool _saving = false;

  int? get _editId {
    final r = widget.initialRow;
    if (r == null) return null;
    final id = _toInt(r['id']);
    return id > 0 ? id : null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  String _fmtDec(double v) {
    if (v == v.roundToDouble()) {
      return v.toStringAsFixed(0);
    }
    return v.toStringAsFixed(2);
  }

  void _applyInitialFromRow() {
    final r = widget.initialRow;
    if (r == null) return;
    _packId = _toInt(r['pack_id']);
    _etudiantId = _toInt(r['etudiant_id']);
    final t = '${r['tarification'] ?? 'mensuel'}'.toLowerCase().trim();
    if (const {'mensuel', 'annuel', 'trimestriel'}.contains(t)) {
      _tarif = t;
    }
    final st = '${r['statut'] ?? 'actif'}'.toLowerCase().trim();
    if (const {'actif', 'suspendu', 'expire', 'brouillon'}.contains(st)) {
      _statut = st;
    }
    final tp = r['taxe_est_pourcent'];
    _taxPct = tp == true || tp == 1 || tp == '1' || '${tp ?? ''}' == '1';
    _taxVal.text = _fmtDec(_toD(r['taxe_valeur']));
    final rp = r['remise_est_pourcent'];
    _remPct = rp == true || rp == 1 || rp == '1' || '${rp ?? ''}' == '1';
    _remVal.text = _fmtDec(_toD(r['remise_valeur']));
    _remarque.text = '${r['remarque'] ?? ''}';
    final y = '${r['annee_academique'] ?? ''}'.trim();
    if (y.isNotEmpty) {
      _anneeBadge = y;
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final pRes = await _packsRepo.list(query: const {'per_page': 200});
      final pRaw = pRes['data'];
      _packs = pRaw is Map && pRaw['packs'] is List
          ? (pRaw['packs'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList()
          : [];

      final eRes = await _etuRepo.list(query: const {'per_page': 500});
      final eRaw = eRes['data'];
      _etudiants = eRaw is List
          ? eRaw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];

      final cRes = await _centreRepo.parametres();
      final root = cRes['data'];
      if (root is Map) {
        final p = root['parametres'];
        if (p is Map) {
          _anneeBadge = '${p['annee_scolaire_courante'] ?? ''}'.trim();
        }
      }
      _applyInitialFromRow();
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _taxVal.dispose();
    _remVal.dispose();
    _remarque.dispose();
    super.dispose();
  }

  double _parseMoney(String s) {
    final t = s.trim().replaceAll(',', '.');
    return double.tryParse(t) ?? 0;
  }

  double _basePrix() {
    if (_packId == null) return 0;
    for (final p in _packs) {
      if (_toInt(p['id']) == _packId) {
        return _toD(p['prix']);
      }
    }
    return 0;
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  double _toD(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _fmtMAD(double v) {
    final n = (v * 100).round() / 100.0;
    final s =
        n == n.roundToDouble() ? n.toStringAsFixed(0) : n.toStringAsFixed(2);
    return 'MAD$s';
  }

  Future<void> _submit() async {
    if (_packId == null || _etudiantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('admin_ui.abonnements.err_select_frais_etudiant'.tr()),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final payload = <String, dynamic>{
        'etudiant_id': _etudiantId,
        'pack_id': _packId,
        'tarification': _tarif,
        'statut': _statut,
        'taxe_est_pourcent': _taxPct,
        'taxe_valeur': _parseMoney(_taxVal.text),
        'remise_est_pourcent': _remPct,
        'remise_valeur': _parseMoney(_remVal.text),
        'remarque': _remarque.text.trim(),
      };
      final editId = _editId;
      if (editId != null) {
        await _repo.update(editId, payload);
        if (mounted) Navigator.pop(context, 'updated');
      } else {
        await _repo.create(payload);
        if (mounted) Navigator.pop(context, 'created');
      }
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

  @override
  Widget build(BuildContext context) {
    final base = _basePrix();
    final tot = _computeTotals(
      base,
      _taxPct,
      _parseMoney(_taxVal.text),
      _remPct,
      _parseMoney(_remVal.text),
    );

    final screenW = MediaQuery.sizeOf(context).width;
    final dialogMax = screenW > 900 ? 900.0 : screenW - 48;
    final dialogMin = dialogMax < 700 ? dialogMax : 700.0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 12,
      shadowColor: const Color(0x42000000),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogMax,
          minWidth: dialogMin,
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: _loading
            ? const Padding(
                padding: EdgeInsets.all(56),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 24, 16, 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              Text(
                                'admin_ui.abonnements.dialog_add_title'.tr(),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E3A5F),
                                  letterSpacing: -0.3,
                                ),
                              ),
                              if (_anneeBadge.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _anneeBadge,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0369A1),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .closeButtonTooltip,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, size: 22),
                          style: IconButton.styleFrom(
                            foregroundColor: AdminUiColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(28, 20, 28, 8),
                      child: LayoutBuilder(
                        builder: (context, c) {
                          final narrow = c.maxWidth < 560;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (narrow) ...[
                                _AbonnementDropdownField<int>(
                                  value: _packId,
                                  label:
                                      '${'admin_ui.abonnements.field_frais'.tr()} *',
                                  hint: 'admin_ui.abonnements.field_frais_hint'
                                      .tr(),
                                  items: [
                                    for (final p in _packs)
                                      DropdownMenuItem(
                                        value: _toInt(p['id']),
                                        child: Text(
                                          '${p['nom'] ?? ''} (${_fmtMAD(_toD(p['prix']))})',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) => setState(() => _packId = v),
                                ),
                                const SizedBox(height: 18),
                                _AbonnementDropdownField<int>(
                                  value: _etudiantId,
                                  label:
                                      '${'admin_ui.abonnements.field_etudiant'.tr()} *',
                                  hint:
                                      'admin_ui.abonnements.field_etudiant_hint'
                                          .tr(),
                                  items: [
                                    for (final e in _etudiants)
                                      DropdownMenuItem(
                                        value: _toInt(e['id']),
                                        child: Text(
                                          '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'
                                              .trim(),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _etudiantId = v),
                                ),
                              ] else
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _AbonnementDropdownField<int>(
                                        value: _packId,
                                        label:
                                            '${'admin_ui.abonnements.field_frais'.tr()} *',
                                        hint:
                                            'admin_ui.abonnements.field_frais_hint'
                                                .tr(),
                                        items: [
                                          for (final p in _packs)
                                            DropdownMenuItem(
                                              value: _toInt(p['id']),
                                              child: Text(
                                                '${p['nom'] ?? ''} (${_fmtMAD(_toD(p['prix']))})',
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (v) =>
                                            setState(() => _packId = v),
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _AbonnementDropdownField<int>(
                                        value: _etudiantId,
                                        label:
                                            '${'admin_ui.abonnements.field_etudiant'.tr()} *',
                                        hint:
                                            'admin_ui.abonnements.field_etudiant_hint'
                                                .tr(),
                                        items: [
                                          for (final e in _etudiants)
                                            DropdownMenuItem(
                                              value: _toInt(e['id']),
                                              child: Text(
                                                '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'
                                                    .trim(),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                        ],
                                        onChanged: (v) =>
                                            setState(() => _etudiantId = v),
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 8),
                              Text(
                                'admin_ui.abonnements.field_etudiant_help'.tr(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AdminUiColors.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 18),
                              if (narrow) ...[
                                _AbonnementDropdownField<String>(
                                  value: _tarif,
                                  label: 'admin_ui.abonnements.col_tarif'.tr(),
                                  items: [
                                    DropdownMenuItem(
                                      value: 'mensuel',
                                      child: Text(
                                          'admin_ui.abonnements.tarif_mensuel'
                                              .tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'trimestriel',
                                      child: Text(
                                          'admin_ui.abonnements.tarif_trimestriel'
                                              .tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'annuel',
                                      child: Text(
                                          'admin_ui.abonnements.tarif_annuel'
                                              .tr()),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => _tarif = v);
                                  },
                                ),
                                const SizedBox(height: 18),
                                _AbonnementDropdownField<String>(
                                  value: _statut,
                                  label: 'admin_ui.abonnements.col_statut'.tr(),
                                  items: [
                                    DropdownMenuItem(
                                      value: 'actif',
                                      child: Text('admin_ui.status.actif'.tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'brouillon',
                                      child: Text(
                                          'admin_ui.status.brouillon'.tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'suspendu',
                                      child:
                                          Text('admin_ui.status.suspendu'.tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'expire',
                                      child:
                                          Text('admin_ui.status.expire'.tr()),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => _statut = v);
                                  },
                                ),
                              ] else
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _AbonnementDropdownField<String>(
                                        value: _tarif,
                                        label: 'admin_ui.abonnements.col_tarif'
                                            .tr(),
                                        items: [
                                          DropdownMenuItem(
                                            value: 'mensuel',
                                            child: Text(
                                                'admin_ui.abonnements.tarif_mensuel'
                                                    .tr()),
                                          ),
                                          DropdownMenuItem(
                                            value: 'trimestriel',
                                            child: Text(
                                                'admin_ui.abonnements.tarif_trimestriel'
                                                    .tr()),
                                          ),
                                          DropdownMenuItem(
                                            value: 'annuel',
                                            child: Text(
                                                'admin_ui.abonnements.tarif_annuel'
                                                    .tr()),
                                          ),
                                        ],
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _tarif = v);
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _AbonnementDropdownField<String>(
                                        value: _statut,
                                        label: 'admin_ui.abonnements.col_statut'
                                            .tr(),
                                        items: [
                                          DropdownMenuItem(
                                            value: 'actif',
                                            child: Text(
                                                'admin_ui.status.actif'.tr()),
                                          ),
                                          DropdownMenuItem(
                                            value: 'brouillon',
                                            child: Text(
                                                'admin_ui.status.brouillon'
                                                    .tr()),
                                          ),
                                          DropdownMenuItem(
                                            value: 'suspendu',
                                            child: Text(
                                                'admin_ui.status.suspendu'
                                                    .tr()),
                                          ),
                                          DropdownMenuItem(
                                            value: 'expire',
                                            child: Text(
                                                'admin_ui.status.expire'.tr()),
                                          ),
                                        ],
                                        onChanged: (v) {
                                          if (v != null) {
                                            setState(() => _statut = v);
                                          }
                                        },
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 20),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _TaxRemiseSectionCard(
                                      isTax: true,
                                      titleKey:
                                          'admin_ui.abonnements.tax_label',
                                      isPct: _taxPct,
                                      onPctChanged: (v) =>
                                          setState(() => _taxPct = v),
                                      controller: _taxVal,
                                      suffixPct: _taxPct,
                                      onFieldChanged: () => setState(() {}),
                                      computedLabelKey:
                                          'admin_ui.abonnements.tax_computed',
                                      computedAmount:
                                          _fmtMAD(tot['montant_taxe']!),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: _TaxRemiseSectionCard(
                                      isTax: false,
                                      titleKey:
                                          'admin_ui.abonnements.remise_label',
                                      isPct: _remPct,
                                      onPctChanged: (v) =>
                                          setState(() => _remPct = v),
                                      controller: _remVal,
                                      suffixPct: _remPct,
                                      onFieldChanged: () => setState(() {}),
                                      computedLabelKey:
                                          'admin_ui.abonnements.remise_computed',
                                      computedAmount:
                                          _fmtMAD(tot['montant_remise']!),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              _AmountSummaryBar(
                                sousTotal: _fmtMAD(tot['sous_total']!),
                                taxe: _fmtMAD(tot['montant_taxe']!),
                                remise: '-${_fmtMAD(tot['montant_remise']!)}',
                                total: _fmtMAD(tot['total']!),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'admin_ui.abonnements.remark'.tr(),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: Color(0xFF1E3A5F),
                                ),
                              ),
                              const SizedBox(height: 8),
                              _RemarkMultilineField(controller: _remarque),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(28, 16, 28, 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(
                          onPressed:
                              _saving ? null : () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 14),
                            side: const BorderSide(color: AdminUiColors.border),
                          ),
                          child: Text('admin_ui.form.cancel'.tr()),
                        ),
                        const SizedBox(width: 12),
                        FilledButton(
                          onPressed: _saving ? null : _submit,
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF1E3A5F),
                            foregroundColor: const Color(0xFFFFFFFF),
                            elevation: 2,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 14),
                          ),
                          child: _saving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFFFFFFFF),
                                  ),
                                )
                              : Text(
                                  (widget.initialRow == null
                                          ? 'admin_ui.abonnements.submit_add'
                                          : 'admin_ui.abonnements.submit_edit')
                                      .tr(),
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
}

/// Liste déroulante avec style SaaS homogène (labels lisibles, pas en majuscules forcées).
class _AbonnementDropdownField<T> extends StatelessWidget {
  const _AbonnementDropdownField({
    required this.value,
    required this.label,
    this.hint,
    required this.items,
    required this.onChanged,
  });

  final T? value;
  final String label;
  final String? hint;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;

  static const _borderRadius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        alignLabelWithHint: hint != null,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: const OutlineInputBorder(borderRadius: _borderRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide:
              BorderSide(color: AdminUiColors.border.withValues(alpha: 0.9)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide: BorderSide(color: Color(0xFF1E3A5F), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF4B5563),
        ),
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

class _RemarkMultilineField extends StatelessWidget {
  const _RemarkMultilineField({required this.controller});

  final TextEditingController controller;

  static const _borderRadius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      minLines: 3,
      maxLines: 5,
      decoration: InputDecoration(
        hintText: 'admin_ui.abonnements.remark_hint'.tr(),
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: const OutlineInputBorder(borderRadius: _borderRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide:
              BorderSide(color: AdminUiColors.border.withValues(alpha: 0.9)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide: BorderSide(color: Color(0xFF1E3A5F), width: 1.5),
        ),
        contentPadding: const EdgeInsets.all(14),
      ),
    );
  }
}

class _TaxRemiseSectionCard extends StatelessWidget {
  const _TaxRemiseSectionCard({
    required this.isTax,
    required this.titleKey,
    required this.isPct,
    required this.onPctChanged,
    required this.controller,
    required this.suffixPct,
    required this.onFieldChanged,
    required this.computedLabelKey,
    required this.computedAmount,
  });

  final bool isTax;
  final String titleKey;
  final bool isPct;
  final ValueChanged<bool> onPctChanged;
  final TextEditingController controller;
  final bool suffixPct;
  final VoidCallback onFieldChanged;
  final String computedLabelKey;
  final String computedAmount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F3FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE9E5F5)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            titleKey.tr(),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: Color(0xFF1E3A5F),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  isTax
                      ? 'admin_ui.abonnements.type_taxe'.tr()
                      : 'admin_ui.abonnements.type_remise'.tr(),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ),
              SegmentedButton<bool>(
                style: ButtonStyle(
                  visualDensity: VisualDensity.compact,
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(horizontal: 4),
                  ),
                ),
                segments: const [
                  ButtonSegment<bool>(value: true, label: Text('%')),
                  ButtonSegment<bool>(value: false, label: Text('MAD')),
                ],
                selected: {isPct},
                onSelectionChanged: (s) => onPctChanged(s.first),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            onChanged: (_) => onFieldChanged(),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFFFFFFFF),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                    color: AdminUiColors.border.withValues(alpha: 0.9)),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(10)),
                borderSide: BorderSide(color: Color(0xFF1E3A5F), width: 1.5),
              ),
              suffixText: suffixPct ? '%' : 'MAD',
            ),
          ),
          const SizedBox(height: 10),
          Text(
            computedLabelKey.tr(namedArgs: {'amount': computedAmount}),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: AdminUiColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountSummaryBar extends StatelessWidget {
  const _AmountSummaryBar({
    required this.sousTotal,
    required this.taxe,
    required this.remise,
    required this.total,
  });

  final String sousTotal;
  final String taxe;
  final String remise;
  final String total;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF000000).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'admin_ui.abonnements.summary_title'.tr(),
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: Color(0xFF1E3A5F),
            ),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 520;
              final metrics = <Widget>[
                _SummaryMetric(
                  icon: Icons.receipt_long_outlined,
                  labelKey: 'admin_ui.abonnements.summary_subtotal',
                  value: sousTotal,
                  valueColor: AdminUiColors.textPrimary,
                  emphasize: false,
                ),
                _SummaryMetric(
                  icon: Icons.percent_outlined,
                  labelKey: 'admin_ui.abonnements.summary_tax',
                  value: taxe,
                  valueColor: const Color(0xFFD97706),
                  emphasize: false,
                ),
                _SummaryMetric(
                  icon: Icons.sell_outlined,
                  labelKey: 'admin_ui.abonnements.summary_remise',
                  value: remise,
                  valueColor: const Color(0xFF16A34A),
                  emphasize: false,
                ),
                _SummaryMetric(
                  icon: Icons.account_balance_wallet_outlined,
                  labelKey: 'admin_ui.abonnements.summary_total',
                  value: total,
                  valueColor: const Color(0xFF2563EB),
                  emphasize: true,
                ),
              ];
              if (narrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < metrics.length; i++) ...[
                      if (i > 0) const Divider(height: 20),
                      metrics[i],
                    ],
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final w in metrics)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: w,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.labelKey,
    required this.value,
    required this.valueColor,
    required this.emphasize,
  });

  final IconData icon;
  final String labelKey;
  final String value;
  final Color valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: valueColor.withValues(alpha: 0.85)),
        const SizedBox(height: 6),
        Text(
          labelKey.tr(),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            color: AdminUiColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: emphasize ? 17 : 14,
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
