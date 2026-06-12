import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_constants.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_list_export.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_export_dialog.dart';
import 'package:profexcellent/locator.dart';

/// Liste des niveaux scolaires — UI alignée EduSchoolConnect (/levels).
class NiveauxScolairesScreen extends StatefulWidget {
  const NiveauxScolairesScreen({super.key});

  @override
  State<NiveauxScolairesScreen> createState() => _NiveauxScolairesScreenState();
}

enum _NvSort { nom, niveauxAcad, groupes, apprenants, ordre }

class _NiveauxScolairesScreenState extends State<NiveauxScolairesScreen> {
  final _api = locator<ProfSchoolApiClient>();
  final _filterCtrl = TextEditingController();

  bool _loading = true;
  bool _loadingGroupes = false;
  bool _seeding = false;
  bool _syncingOrder = false;
  List<Map<String, dynamic>> _niveaux = [];
  List<Map<String, dynamic>> _groupes = [];

  String _filter = '';
  int _rowsPerPage = 10;
  int _page = 1;
  _NvSort _sort = _NvSort.nom;
  bool _asc = true;

  static const int _rowsAll = 99999;

  bool _ok(dynamic data) => data is Map && data['success'] == true;

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchAllGroupes() async {
    final all = <Map<String, dynamic>>[];
    var page = 1;
    var safety = 0;
    while (safety < 1000) {
      safety++;
      final r = await _api.get(
        '/v2/groupes',
        queryParameters: {'page': page, 'per_page': 100},
      );
      if (!_ok(r.data)) break;
      final list = parseProfSchoolDataList(r.data) ?? [];
      all.addAll(list);
      final meta = (r.data as Map)['meta'];
      if (meta is! Map) break;
      final last = (meta['last_page'] as num?)?.toInt() ?? 1;
      final safeLast = last < 1 ? 1 : last;
      if (page >= safeLast) break;
      page++;
    }
    return all;
  }

  Map<int, ({int g, int l})> _aggregateGroupes() {
    final m = <int, ({int g, int l})>{};
    for (final g in _groupes) {
      final nid = (g['niveau_id'] as num?)?.toInt();
      if (nid == null) continue;
      final prev = m[nid] ?? (g: 0, l: 0);
      final ec = (g['etudiants_count'] as num?)?.toInt() ?? 0;
      m[nid] = (g: prev.g + 1, l: prev.l + ec);
    }
    return m;
  }

  Map<String, int> _countNiveauxParGroupe() {
    final m = <String, int>{};
    for (final n in _niveaux) {
      final gr = '${n['groupe'] ?? ''}';
      m[gr] = (m[gr] ?? 0) + 1;
    }
    return m;
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _loadingGroupes = false;
    });
    try {
      final n = await _api.get('/v2/niveaux');
      if (_ok(n.data)) {
        _niveaux = parseProfSchoolDataList(n.data, 'niveaux') ?? [];
      } else {
        _niveaux = [];
      }
    } catch (_) {
      _niveaux = [];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.load_error'.tr())),
        );
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);

    setState(() => _loadingGroupes = true);
    try {
      _groupes = await _fetchAllGroupes();
    } catch (_) {
      _groupes = [];
    }
    if (mounted) {
      setState(() => _loadingGroupes = false);
    }
  }

  Future<void> _seedMorocco() async {
    setState(() => _seeding = true);
    try {
      final r = await _api
          .post('/v2/niveaux/seed-morocco', data: <String, dynamic>{});
      if (mounted) {
        if (_ok(r.data)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('admin_ui.referentiel.seed_done'.tr())),
          );
          await _reload();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('admin_ui.referentiel.seed_error'.tr())),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.seed_error'.tr())),
        );
      }
    }
    if (mounted) setState(() => _seeding = false);
  }

  String _groupeLabel(String g) => 'packs.niveaux.$g'.tr();

  List<Map<String, dynamic>> _filteredSorted() {
    final q = _filter.trim().toLowerCase();
    var list = List<Map<String, dynamic>>.from(_niveaux);
    if (q.isNotEmpty) {
      list = list
          .where(
            (n) =>
                '${n['nom_fr'] ?? ''}'.toLowerCase().contains(q) ||
                '${n['nom_ar'] ?? ''}'.toLowerCase().contains(q),
          )
          .toList();
    }
    final agg = _aggregateGroupes();
    final perGroupe = _countNiveauxParGroupe();
    int cmp(Map<String, dynamic> a, Map<String, dynamic> b) {
      final ida = (a['id'] as num).toInt();
      final idb = (b['id'] as num).toInt();
      final ga = agg[ida] ?? (g: 0, l: 0);
      final gb = agg[idb] ?? (g: 0, l: 0);
      final gra = '${a['groupe'] ?? ''}';
      final grb = '${b['groupe'] ?? ''}';
      final na = perGroupe[gra] ?? 1;
      final nb = perGroupe[grb] ?? 1;
      int r;
      switch (_sort) {
        case _NvSort.niveauxAcad:
          r = na.compareTo(nb);
          break;
        case _NvSort.groupes:
          r = ga.g.compareTo(gb.g);
          break;
        case _NvSort.apprenants:
          r = ga.l.compareTo(gb.l);
          break;
        case _NvSort.ordre:
          r = ((a['ordre'] as num?) ?? 0).compareTo((b['ordre'] as num?) ?? 0);
          break;
        case _NvSort.nom:
          r = '${a['nom_fr'] ?? ''}'.compareTo('${b['nom_fr'] ?? ''}');
          break;
      }
      return _asc ? r : -r;
    }

    list.sort(cmp);
    return list;
  }

  Future<void> _persistOrdre(List<Map<String, dynamic>> ordered) async {
    setState(() => _syncingOrder = true);
    try {
      for (var i = 0; i < ordered.length; i++) {
        final row = ordered[i];
        final id = (row['id'] as num).toInt();
        final body = <String, dynamic>{
          'nom_fr': '${row['nom_fr'] ?? ''}'.trim(),
          'nom_ar': '${row['nom_ar'] ?? ''}'.trim(),
          'groupe': '${row['groupe'] ?? 'primaire'}',
          'ordre': i + 1,
          if (row['subsection'] != null && row['subsection'] != '')
            'subsection': (row['subsection'] as num).toInt(),
        };
        await _api.dio.put('/v2/niveaux/$id', data: body);
      }
      await _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
        );
      }
    }
    if (mounted) setState(() => _syncingOrder = false);
  }

  void _toggleSort(_NvSort c) {
    setState(() {
      if (_sort == c) {
        _asc = !_asc;
      } else {
        _sort = c;
        _asc = true;
      }
      _page = 1;
    });
  }

  Widget _sortLabel(String key, _NvSort col) {
    final on = _sort == col;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(key.tr(), style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 4),
        Icon(
          Icons.swap_vert,
          size: 16,
          color: on ? AdminUiColors.primary : AdminUiColors.textSecondary,
        ),
      ],
    );
  }

  Future<void> _openNiveauDialog({Map<String, dynamic>? existing}) async {
    final nomFr = TextEditingController(text: '${existing?['nom_fr'] ?? ''}');
    final nomAr = TextEditingController(text: '${existing?['nom_ar'] ?? ''}');
    final ordre = TextEditingController(
      text: '${existing?['ordre'] ?? 1}',
    );
    var groupe = '${existing?['groupe'] ?? 'primaire'}';
    int? subsection = (existing?['subsection'] as num?)?.toInt();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null
                ? 'admin_ui.referentiel.add_level'.tr()
                : 'admin_ui.referentiel.edit_level'.tr(),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nomFr,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.nom_fr'.tr(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nomAr,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.nom_ar'.tr(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(groupe),
                  initialValue: ReferentielConstants.groupes.contains(groupe)
                      ? groupe
                      : 'primaire',
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.groupe'.tr(),
                  ),
                  items: ReferentielConstants.groupes
                      .map(
                        (g) => DropdownMenuItem(
                          value: g,
                          child: Text(_groupeLabel(g)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setLocal(() {
                    groupe = v ?? 'primaire';
                    if (groupe != 'lycee') subsection = null;
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ordre,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.ordre'.tr(),
                  ),
                ),
                if (groupe == 'lycee') ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    key: ValueKey(subsection),
                    initialValue: subsection,
                    decoration: InputDecoration(
                      labelText: 'admin_ui.referentiel.subsection_short'.tr(),
                    ),
                    items: [
                      DropdownMenuItem<int?>(value: null, child: Text('—')),
                      const DropdownMenuItem(value: 1, child: Text('1')),
                      const DropdownMenuItem(value: 2, child: Text('2')),
                      const DropdownMenuItem(value: 3, child: Text('3')),
                    ],
                    onChanged: (v) => setLocal(() => subsection = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('admin_ui.form.cancel'.tr()),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text('admin_ui.form.save'.tr()),
            ),
          ],
        ),
      ),
    );

    if (saved != true || !mounted) {
      nomFr.dispose();
      nomAr.dispose();
      ordre.dispose();
      return;
    }

    final body = <String, dynamic>{
      'nom_fr': nomFr.text.trim(),
      'nom_ar': nomAr.text.trim(),
      'groupe': groupe,
      'ordre': int.tryParse(ordre.text.trim()) ?? 1,
      if (groupe == 'lycee' && subsection != null) 'subsection': subsection,
    };
    nomFr.dispose();
    nomAr.dispose();
    ordre.dispose();

    try {
      if (existing == null) {
        final r = await _api.post('/v2/niveaux', data: body);
        if (!_ok(r.data) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
          );
        }
      } else {
        final id = (existing['id'] as num).toInt();
        final r = await _api.dio.put('/v2/niveaux/$id', data: body);
        if (!_ok(r.data) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
          );
        }
      }
      await _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
        );
      }
    }
  }

  Future<void> _openView(Map<String, dynamic> row) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${row['nom_fr'] ?? ''}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  '${'admin_ui.referentiel.nom_ar'.tr()}: ${row['nom_ar'] ?? '—'}'),
              const SizedBox(height: 8),
              Text(
                '${'admin_ui.referentiel.groupe'.tr()}: ${_groupeLabel('${row['groupe'] ?? ''}')}',
              ),
              const SizedBox(height: 8),
              Text(
                  '${'admin_ui.referentiel.ordre'.tr()}: ${row['ordre'] ?? ''}'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openNiveauDialog(existing: row);
            },
            child: Text('admin_ui.actions.edit'.tr()),
          ),
        ],
      ),
    );
  }

  void _openExportDialog() {
    AdminExportDialog.show(
      context,
      titleKey: 'export_dialog.title',
      fields: const [
        ExportField(labelKey: 'export_dialog.field.nom', key: 'nom'),
        ExportField(
          labelKey: 'export_dialog.field.apprenants',
          key: 'apprenants',
        ),
      ],
      onExportPdf: (keys) => _runExport(keys, 'pdf'),
      onExportExcel: (keys) => _runExport(keys, 'excel'),
      onExportCsv: (keys) => _runExport(keys, 'csv'),
    );
  }

  Future<void> _runExport(Set<String> keys, String mode) async {
    final rows = _filteredSorted();
    final agg = _aggregateGroupes();
    final headers = <String>[];
    if (keys.contains('nom')) headers.add('niveaux.col.nom'.tr());
    if (keys.contains('apprenants')) {
      headers.add('niveaux.col.apprenants'.tr());
    }
    final data = <List<String>>[];
    for (final n in rows) {
      final id = (n['id'] as num).toInt();
      final a = agg[id] ?? (g: 0, l: 0);
      final line = <String>[];
      if (keys.contains('nom')) line.add('${n['nom_fr'] ?? ''}');
      if (keys.contains('apprenants')) line.add('${a.l}');
      if (line.isNotEmpty) data.add(line);
    }
    if (headers.isEmpty) return;
    final title = 'niveaux.list'.tr();
    try {
      if (mode == 'pdf') {
        await ReferentielListExport.sharePdf(
          title: title,
          headers: headers,
          rows: data,
          filename: 'niveaux.pdf',
        );
      } else if (mode == 'csv') {
        await ReferentielListExport.shareCsv(
          headers: headers,
          rows: data,
          filename: 'niveaux.csv',
        );
      } else {
        await ReferentielListExport.shareExcel(
          headers: headers,
          rows: data,
          filename: 'niveaux.xlsx',
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
        );
      }
    }
  }

  void _openTrashDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('niveaux.deleted_records'.tr()),
        content: Text('niveaux.trash_empty'.tr()),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
        ],
      ),
    );
  }

  void _openFilterDialog() {
    _filterCtrl.text = _filter;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('niveaux.filter'.tr()),
        content: TextField(
          controller: _filterCtrl,
          decoration: InputDecoration(
            hintText: 'niveaux.filter_hint'.tr(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                _filter = _filterCtrl.text;
                _page = 1;
              });
              Navigator.pop(ctx);
            },
            child: Text('admin_ui.form.save'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _chip({
    required String text,
    required Color fg,
    required Color bg,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _filteredSorted();
    final perPage = _rowsPerPage >= _rowsAll ? sorted.length : _rowsPerPage;
    final effPer = perPage <= 0 ? 10 : perPage;
    final totalPages = sorted.isEmpty
        ? 1
        : ((sorted.length + effPer - 1) ~/ effPer).clamp(1, 99999);
    _page = _page.clamp(1, totalPages);
    final start = (_page - 1) * effPer;
    final pageItems = sorted.skip(start).take(effPer).toList();

    final agg = _aggregateGroupes();
    final perGroupeCount = _countNiveauxParGroupe();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Titre : shell [AdminShellScreen] — barre d’actions seulement.
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AdminUiLayout.pageGutter,
            8,
            AdminUiLayout.pageGutter,
            12,
          ),
          child: Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                SizedBox(
                  width: 40,
                  height: 40,
                  child: OutlinedButton(
                    onPressed: _loading ? null : _reload,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      foregroundColor: AdminUiColors.textSecondary,
                      side: const BorderSide(color: AdminUiColors.border),
                    ),
                    child: const Icon(Icons.refresh, size: 20),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _loading ? null : () => _openNiveauDialog(),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text('niveaux.add'.tr()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminUiColors.primary,
                    foregroundColor: const Color(0xFFFFFFFF),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: (_loading || _seeding) ? null : _seedMorocco,
                  icon: _seeding
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: Text('admin_ui.referentiel.seed_morocco'.tr()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminUiColors.textPrimary,
                    side: const BorderSide(color: AdminUiColors.border),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openExportDialog,
                  icon: const Icon(Icons.arrow_drop_down, size: 22),
                  label: Text('niveaux.export'.tr()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminUiColors.textPrimary,
                    side: const BorderSide(color: AdminUiColors.border),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _openTrashDialog,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text('niveaux.deleted_records'.tr()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminUiColors.error,
                    foregroundColor: const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_loadingGroupes) const LinearProgressIndicator(minHeight: 2),
        if (_niveaux.isEmpty && !_loading)
          MaterialBanner(
            content: Text('admin_ui.referentiel.empty_hint'.tr()),
            actions: [
              TextButton(
                onPressed: _seeding ? null : _seedMorocco,
                child: Text('admin_ui.referentiel.seed_morocco'.tr()),
              ),
            ],
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AdminUiLayout.pageGutter,
              0,
              AdminUiLayout.pageGutter,
              16,
            ),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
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
                                  'niveaux.list'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openFilterDialog,
                                icon: const Icon(Icons.filter_list, size: 18),
                                label: Text('niveaux.filter_btn'.tr()),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AdminUiColors.textPrimary,
                                  side: const BorderSide(
                                    color: AdminUiColors.border,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          child: Row(
                            children: [
                              Text(
                                'niveaux.row_per_page'.tr(),
                                style: const TextStyle(fontSize: 13),
                              ),
                              const SizedBox(width: 8),
                              DropdownButton<int>(
                                value: _rowsPerPage >= _rowsAll
                                    ? _rowsAll
                                    : _rowsPerPage,
                                items: [
                                  DropdownMenuItem(
                                      value: 10, child: Text('10')),
                                  DropdownMenuItem(
                                      value: 25, child: Text('25')),
                                  DropdownMenuItem(
                                      value: 50, child: Text('50')),
                                  DropdownMenuItem(
                                    value: _rowsAll,
                                    child: Text('niveaux.all_rows'.tr()),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _rowsPerPage = v;
                                    _page = 1;
                                    if (v >= _rowsAll) {
                                      _sort = _NvSort.ordre;
                                      _asc = true;
                                    }
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'niveaux.entries'.tr(),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        _tableHeader(),
                        if (_syncingOrder)
                          const LinearProgressIndicator(minHeight: 2),
                        Expanded(
                          child: _rowsPerPage >= _rowsAll
                              ? ReorderableListView.builder(
                                  buildDefaultDragHandles: false,
                                  itemCount: sorted.length,
                                  onReorder: (o, n) async {
                                    if (n > o) n--;
                                    final list = _filteredSorted();
                                    final x = list.removeAt(o);
                                    list.insert(n, x);
                                    await _persistOrdre(list);
                                  },
                                  itemBuilder: (ctx, i) {
                                    final row = sorted[i];
                                    return _niveauRow(
                                      key: ValueKey(row['id']),
                                      row: row,
                                      agg: agg,
                                      perGroupeCount: perGroupeCount,
                                      index: i,
                                      reorderable: true,
                                    );
                                  },
                                )
                              : ListView.builder(
                                  itemCount: pageItems.length,
                                  itemBuilder: (ctx, i) {
                                    final row = pageItems[i];
                                    return _niveauRow(
                                      key: ValueKey(row['id']),
                                      row: row,
                                      agg: agg,
                                      perGroupeCount: perGroupeCount,
                                      index: start + i,
                                      reorderable: false,
                                    );
                                  },
                                ),
                        ),
                        _pagination(totalPages),
                      ],
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _tableHeader() {
    return Material(
      color: AdminUiColors.escTableHeaderBg,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            const SizedBox(width: 28),
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => _toggleSort(_NvSort.nom),
                child: _sortLabel('niveaux.col.nom', _NvSort.nom),
              ),
            ),
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => _toggleSort(_NvSort.niveauxAcad),
                child: _sortLabel(
                  'niveaux.col.academic_levels',
                  _NvSort.niveauxAcad,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () => _toggleSort(_NvSort.groupes),
                child: _sortLabel('niveaux.col.groupes', _NvSort.groupes),
              ),
            ),
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () => _toggleSort(_NvSort.apprenants),
                child: _sortLabel(
                  'niveaux.col.apprenants',
                  _NvSort.apprenants,
                ),
              ),
            ),
            SizedBox(
              width: 56,
              child: Text(
                'niveaux.col.actions'.tr(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _niveauRow({
    required Key key,
    required Map<String, dynamic> row,
    required Map<int, ({int g, int l})> agg,
    required Map<String, int> perGroupeCount,
    required int index,
    required bool reorderable,
  }) {
    final id = (row['id'] as num).toInt();
    final a = agg[id] ?? (g: 0, l: 0);
    final gr = '${row['groupe'] ?? ''}';
    final nCycle = perGroupeCount[gr] ?? 1;
    final nom = '${row['nom_fr'] ?? ''}';

    return Material(
      key: key,
      color: index.isOdd ? AdminUiColors.rowStripeOdd : const Color(0xFFFFFFFF),
      child: InkWell(
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 28,
                child: reorderable
                    ? ReorderableDragStartListener(
                        index: index,
                        child: const Icon(
                          Icons.drag_indicator,
                          color: AdminUiColors.textSecondary,
                        ),
                      )
                    : const Icon(
                        Icons.drag_indicator,
                        color: AdminUiColors.textSecondary,
                      ),
              ),
              Expanded(
                flex: 3,
                child: Text(nom, style: const TextStyle(fontSize: 14)),
              ),
              Expanded(
                flex: 3,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _chip(
                      text: 'niveaux.chip_levels_count'.tr(
                        namedArgs: {'n': '$nCycle'},
                      ),
                      fg: AdminUiColors.escTeal,
                      bg: AdminUiColors.escTealMuted,
                      icon: Icons.school_outlined,
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _openNiveauDialog(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AdminUiColors.escTeal,
                        side: const BorderSide(color: AdminUiColors.escTeal),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        'niveaux.add_niveau'.tr(),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: a.g == 0
                    ? _chip(
                        text: 'niveaux.no_groupe'.tr(),
                        fg: AdminUiColors.escAmber,
                        bg: AdminUiColors.escAmber.withValues(alpha: 0.12),
                        icon: Icons.groups_outlined,
                      )
                    : _chip(
                        text: 'niveaux.count_groupes'.tr(
                          namedArgs: {'n': '${a.g}'},
                        ),
                        fg: AdminUiColors.textPrimary,
                        bg: AdminUiColors.surfaceMuted,
                        icon: Icons.groups_outlined,
                      ),
              ),
              Expanded(
                flex: 2,
                child: a.l == 0
                    ? _chip(
                        text: 'niveaux.no_apprenant'.tr(),
                        fg: AdminUiColors.textSecondary,
                        bg: AdminUiColors.surfaceMuted,
                        icon: Icons.person_outline,
                      )
                    : _chip(
                        text: 'niveaux.count_apprenants'.tr(
                          namedArgs: {'n': '${a.l}'},
                        ),
                        fg: AdminUiColors.textPrimary,
                        bg: AdminUiColors.surfaceMuted,
                        icon: Icons.person_outline,
                      ),
              ),
              SizedBox(
                width: 56,
                child: IconButton(
                  onPressed: () => _openView(row),
                  icon: const Icon(Icons.visibility_outlined, size: 20),
                  style: IconButton.styleFrom(
                    foregroundColor: AdminUiColors.textSecondary,
                    side: const BorderSide(color: AdminUiColors.border),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pagination(int totalPages) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: _page > 1 ? () => setState(() => _page--) : null,
            child: Text('niveaux.prev'.tr()),
          ),
          const SizedBox(width: 8),
          for (var p = 1; p <= totalPages && p <= 7; p++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: p == _page
                  ? FilledButton(
                      onPressed: null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(40, 36),
                        backgroundColor: AdminUiColors.primary,
                      ),
                      child: Text('$p'),
                    )
                  : OutlinedButton(
                      onPressed: () => setState(() => _page = p),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(40, 36),
                      ),
                      child: Text('$p'),
                    ),
            ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed:
                _page < totalPages ? () => setState(() => _page++) : null,
            child: Text('niveaux.next'.tr()),
          ),
        ],
      ),
    );
  }
}
