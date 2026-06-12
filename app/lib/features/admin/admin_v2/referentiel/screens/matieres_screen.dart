import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/matiere_subtopics_store.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_constants.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/referentiel_list_export.dart';
import 'package:profexcellent/features/admin/admin_v2/referentiel/screens/matieres_import_screen.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_export_dialog.dart';
import 'package:profexcellent/locator.dart';

/// Liste des matières — UI alignée EduSchoolConnect (/subjects).
class MatieresScreen extends StatefulWidget {
  const MatieresScreen({super.key});

  @override
  State<MatieresScreen> createState() => _MatieresScreenState();
}

enum _MatSort { nom, sousSujets, enseignants, sessions }

class _MatieresScreenState extends State<MatieresScreen> {
  final _api = locator<ProfSchoolApiClient>();
  final _filterCtrl = TextEditingController();

  bool _loading = true;
  bool _loadingCounts = false;
  bool _seeding = false;
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> _enseignants = [];
  List<Map<String, dynamic>> _seances = [];
  Map<int, List<String>> _subtopics = {};

  String _filter = '';
  int _rowsPerPage = 10;
  int _page = 1;
  _MatSort _sort = _MatSort.nom;
  bool _asc = true;

  static const int _rowsAll = 99999;

  bool _ok(dynamic data) => data is Map && data['success'] == true;

  @override
  void dispose() {
    _filterCtrl.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _fetchAllPages(
    String path,
  ) async {
    final all = <Map<String, dynamic>>[];
    var page = 1;
    var safety = 0;
    while (safety < 1000) {
      safety++;
      final r = await _api.get(
        path,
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

  Map<int, int> _teachersPerMatiere() {
    final byMatiere = <int, Set<int>>{};
    for (final e in _enseignants) {
      final eid = (e['id'] as num?)?.toInt();
      if (eid == null) continue;
      final mats = e['matieres'];
      if (mats is! List) continue;
      for (final x in mats) {
        if (x is! Map) continue;
        final id = (x['id'] as num?)?.toInt();
        if (id == null) continue;
        byMatiere.putIfAbsent(id, () => <int>{}).add(eid);
      }
    }
    return byMatiere.map((k, v) => MapEntry(k, v.length));
  }

  Map<int, int> _sessionsPerMatiere() {
    final m = <int, int>{};
    for (final s in _seances) {
      final id = (s['matiere_id'] as num?)?.toInt();
      if (id == null) continue;
      m[id] = (m[id] ?? 0) + 1;
    }
    return m;
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _loadingCounts = false;
    });
    try {
      final mat = await _api.get('/v2/matieres');
      final subs = await MatiereSubtopicsStore.loadAll();
      if (_ok(mat.data)) {
        _matieres = parseProfSchoolDataList(mat.data, 'matieres') ?? [];
      } else {
        _matieres = [];
      }
      _subtopics = subs;
    } catch (_) {
      _matieres = [];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.load_error'.tr())),
        );
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);

    setState(() => _loadingCounts = true);
    try {
      final results = await Future.wait([
        _fetchAllPages('/v2/enseignants'),
        _fetchAllPages('/v2/seances'),
      ]);
      _enseignants = results[0];
      _seances = results[1];
    } catch (_) {
      _enseignants = [];
      _seances = [];
    }
    if (mounted) {
      setState(() => _loadingCounts = false);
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

  String _categorieLabel(String c) => 'packs.categories.$c'.tr();

  List<Map<String, dynamic>> _filteredSorted() {
    final q = _filter.trim().toLowerCase();
    var list = List<Map<String, dynamic>>.from(_matieres);
    if (q.isNotEmpty) {
      list = list
          .where((m) => '${m['nom'] ?? ''}'.toLowerCase().contains(q))
          .toList();
    }
    final tp = _teachersPerMatiere();
    final sp = _sessionsPerMatiere();
    int cmp(Map<String, dynamic> a, Map<String, dynamic> b) {
      final ida = (a['id'] as num).toInt();
      final idb = (b['id'] as num).toInt();
      final sa = _subtopics[ida]?.length ?? 0;
      final sb = _subtopics[idb]?.length ?? 0;
      final ta = tp[ida] ?? 0;
      final tb = tp[idb] ?? 0;
      final pa = sp[ida] ?? 0;
      final pb = sp[idb] ?? 0;
      int r;
      switch (_sort) {
        case _MatSort.sousSujets:
          r = sa.compareTo(sb);
          break;
        case _MatSort.enseignants:
          r = ta.compareTo(tb);
          break;
        case _MatSort.sessions:
          r = pa.compareTo(pb);
          break;
        case _MatSort.nom:
          r = '${a['nom'] ?? ''}'.compareTo('${b['nom'] ?? ''}');
          break;
      }
      return _asc ? r : -r;
    }

    list.sort(cmp);
    return list;
  }

  void _toggleSort(_MatSort c) {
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

  Widget _sortLabel(String key, _MatSort col) {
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

  Future<void> _openMatiereDialog({Map<String, dynamic>? existing}) async {
    final nom = TextEditingController(text: '${existing?['nom'] ?? ''}');
    var categorie = '${existing?['categorie'] ?? 'litteraire'}';
    var ng = '${existing?['niveau_group'] ?? 'primaire'}';
    if (!ReferentielConstants.categories.contains(categorie)) {
      categorie = 'litteraire';
    }
    if (!ReferentielConstants.groupes.contains(ng)) ng = 'primaire';

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            existing == null
                ? 'admin_ui.referentiel.add_subject'.tr()
                : 'admin_ui.referentiel.edit_subject'.tr(),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nom,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.nom'.tr(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(categorie),
                  initialValue: categorie,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.referentiel.categorie'.tr(),
                  ),
                  items: ReferentielConstants.categories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(_categorieLabel(c)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) =>
                      setLocal(() => categorie = v ?? 'litteraire'),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey(ng),
                  initialValue: ng,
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
                  onChanged: (v) => setLocal(() => ng = v ?? 'primaire'),
                ),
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
      nom.dispose();
      return;
    }

    final body = <String, dynamic>{
      'nom': nom.text.trim(),
      'categorie': categorie,
      'niveau_group': ng,
    };
    nom.dispose();

    try {
      if (existing == null) {
        final r = await _api.post('/v2/matieres', data: body);
        if (!_ok(r.data) && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
          );
        }
      } else {
        final id = (existing['id'] as num).toInt();
        final r = await _api.dio.put('/v2/matieres/$id', data: body);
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

  Future<void> _deleteMatiere(Map<String, dynamic> row) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.form.delete'.tr()),
        content: Text('admin_ui.referentiel.delete_subject_confirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('admin_ui.form.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final id = (row['id'] as num).toInt();
      final r = await _api.dio.delete('/v2/matieres/$id');
      if (!_ok(r.data) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.referentiel.save_error'.tr())),
        );
      }
      final subs = Map<int, List<String>>.from(_subtopics)..remove(id);
      await MatiereSubtopicsStore.saveAll(subs);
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
        title: Text('${row['nom'] ?? ''}'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${'admin_ui.referentiel.categorie'.tr()}: ${_categorieLabel('${row['categorie'] ?? ''}')}',
              ),
              const SizedBox(height: 8),
              Text(
                '${'admin_ui.referentiel.groupe'.tr()}: ${_groupeLabel('${row['niveau_group'] ?? ''}')}',
              ),
            ],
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

  Future<void> _addSubtopic(int matiereId) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('matieres.add_sous_sujet'.tr()),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(
            hintText: 'matieres.sous_sujet_hint'.tr(),
          ),
          autofocus: true,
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
    );
    if (ok != true || !mounted) {
      ctrl.dispose();
      return;
    }
    await MatiereSubtopicsStore.addSubtopic(matiereId, ctrl.text);
    ctrl.dispose();
    await _reload();
  }

  void _openExportDialog() {
    AdminExportDialog.show(
      context,
      titleKey: 'export_dialog.title',
      fields: const [
        ExportField(labelKey: 'export_dialog.field.nom', key: 'nom'),
        ExportField(
          labelKey: 'export_dialog.field.sous_sujets',
          key: 'sous_sujets',
        ),
        ExportField(
          labelKey: 'export_dialog.field.count_sous_sujets',
          key: 'count_sous_sujets',
        ),
      ],
      onExportPdf: (k) => _runExport(k, 'pdf'),
      onExportExcel: (k) => _runExport(k, 'excel'),
      onExportCsv: (k) => _runExport(k, 'csv'),
    );
  }

  Future<void> _runExport(Set<String> keys, String mode) async {
    final rows = _filteredSorted();
    final headers = <String>[];
    if (keys.contains('nom')) headers.add('matieres.col.nom'.tr());
    if (keys.contains('sous_sujets')) {
      headers.add('matieres.col.sous_sujets'.tr());
    }
    if (keys.contains('count_sous_sujets')) {
      headers.add('export_dialog.field.count_sous_sujets'.tr());
    }
    final data = <List<String>>[];
    for (final m in rows) {
      final id = (m['id'] as num).toInt();
      final subs = _subtopics[id] ?? [];
      final line = <String>[];
      if (keys.contains('nom')) line.add('${m['nom'] ?? ''}');
      if (keys.contains('sous_sujets')) line.add(subs.join('; '));
      if (keys.contains('count_sous_sujets')) line.add('${subs.length}');
      if (line.isNotEmpty) data.add(line);
    }
    if (headers.isEmpty) return;
    final title = 'matieres.list'.tr();
    try {
      if (mode == 'pdf') {
        await ReferentielListExport.sharePdf(
          title: title,
          headers: headers,
          rows: data,
          filename: 'matieres.pdf',
        );
      } else if (mode == 'csv') {
        await ReferentielListExport.shareCsv(
          headers: headers,
          rows: data,
          filename: 'matieres.csv',
        );
      } else {
        await ReferentielListExport.shareExcel(
          headers: headers,
          rows: data,
          filename: 'matieres.xlsx',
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
        title: Text('matieres.deleted_records'.tr()),
        content: Text('matieres.trash_empty'.tr()),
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
        title: Text('matieres.filter'.tr()),
        content: TextField(
          controller: _filterCtrl,
          decoration: InputDecoration(
            hintText: 'matieres.filter_hint'.tr(),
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

  Widget _chipOutline({
    required String text,
    required Color fg,
    IconData? icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.45)),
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
    final tp = _teachersPerMatiere();
    final sp = _sessionsPerMatiere();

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
                  onPressed: _loading ? null : () => _openMatiereDialog(),
                  icon: const Icon(Icons.add, size: 20),
                  label: Text('matieres.add'.tr()),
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
                FilledButton.icon(
                  onPressed: _loading
                      ? null
                      : () => context.push(MatieresImportScreen.path),
                  icon: const Icon(Icons.upload_file_outlined, size: 18),
                  label: Text('matieres.import.action'.tr()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminUiColors.success,
                    foregroundColor: const Color(0xFFFFFFFF),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _openExportDialog,
                  icon: const Icon(Icons.arrow_drop_down, size: 22),
                  label: Text('matieres.export'.tr()),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminUiColors.textPrimary,
                    side: const BorderSide(color: AdminUiColors.border),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _openTrashDialog,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text('matieres.deleted_records'.tr()),
                  style: FilledButton.styleFrom(
                    backgroundColor: AdminUiColors.error,
                    foregroundColor: const Color(0xFFFFFFFF),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_loadingCounts) const LinearProgressIndicator(minHeight: 2),
        if (_matieres.isEmpty && !_loading)
          MaterialBanner(
            content: Text('admin_ui.referentiel.empty_hint_subjects'.tr()),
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
                                  'matieres.list'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _openFilterDialog,
                                icon: const Icon(Icons.filter_list, size: 18),
                                label: Text('matieres.filter_btn'.tr()),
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
                                'matieres.row_per_page'.tr(),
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
                                    child: Text('matieres.all_rows'.tr()),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v == null) return;
                                  setState(() {
                                    _rowsPerPage = v;
                                    _page = 1;
                                  });
                                },
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'matieres.entries'.tr(),
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        _tableHeader(),
                        Expanded(
                          child: ListView.builder(
                            itemCount: pageItems.length,
                            itemBuilder: (ctx, i) {
                              final row = pageItems[i];
                              return _matRow(
                                row: row,
                                tp: tp,
                                sp: sp,
                                stripe: (start + i).isOdd,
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
                onTap: () => _toggleSort(_MatSort.nom),
                child: _sortLabel('matieres.col.nom', _MatSort.nom),
              ),
            ),
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => _toggleSort(_MatSort.sousSujets),
                child: _sortLabel(
                  'matieres.col.sous_sujets',
                  _MatSort.sousSujets,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () => _toggleSort(_MatSort.enseignants),
                child: _sortLabel(
                  'matieres.col.enseignants',
                  _MatSort.enseignants,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () => _toggleSort(_MatSort.sessions),
                child: _sortLabel('matieres.col.sessions', _MatSort.sessions),
              ),
            ),
            SizedBox(
              width: 112,
              child: Text(
                'matieres.col.actions'.tr(),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _matRow({
    required Map<String, dynamic> row,
    required Map<int, int> tp,
    required Map<int, int> sp,
    required bool stripe,
  }) {
    final id = (row['id'] as num).toInt();
    final tCount = tp[id] ?? 0;
    final sCount = sp[id] ?? 0;

    return Material(
      color: stripe ? AdminUiColors.rowStripeOdd : const Color(0xFFFFFFFF),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(
              width: 28,
              child: Icon(
                Icons.drag_indicator,
                color: AdminUiColors.textSecondary,
              ),
            ),
            Expanded(
              flex: 3,
              child: Text('${row['nom'] ?? ''}',
                  style: const TextStyle(fontSize: 14)),
            ),
            Expanded(
              flex: 3,
              child: OutlinedButton.icon(
                onPressed: () => _addSubtopic(id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AdminUiColors.escTeal,
                  side: const BorderSide(color: AdminUiColors.escTeal),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                icon: const Icon(Icons.add, size: 16),
                label: Text(
                  'matieres.add_sous_sujet'.tr(),
                  style: const TextStyle(fontSize: 11),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: tCount == 0
                  ? _chipOutline(
                      text: 'matieres.no_enseignant'.tr(),
                      fg: AdminUiColors.textSecondary,
                      icon: Icons.person_outline,
                    )
                  : _chipOutline(
                      text: 'matieres.count_enseignants'.tr(
                        namedArgs: {'n': '$tCount'},
                      ),
                      fg: AdminUiColors.textPrimary,
                      icon: Icons.person_outline,
                    ),
            ),
            Expanded(
              flex: 2,
              child: sCount == 0
                  ? _chipOutline(
                      text: 'matieres.no_session'.tr(),
                      fg: AdminUiColors.escAmber,
                      icon: Icons.calendar_today_outlined,
                    )
                  : _chipOutline(
                      text: 'matieres.count_sessions'.tr(
                        namedArgs: {'n': '$sCount'},
                      ),
                      fg: AdminUiColors.textPrimary,
                      icon: Icons.calendar_today_outlined,
                    ),
            ),
            SizedBox(
              width: 112,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    onPressed: () => _openView(row),
                    icon: const Icon(Icons.visibility_outlined, size: 18),
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: AdminUiColors.border),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _openMatiereDialog(existing: row),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    style: IconButton.styleFrom(
                      side: const BorderSide(color: AdminUiColors.border),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _deleteMatiere(row),
                    icon: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: AdminUiColors.error,
                    ),
                    style: IconButton.styleFrom(
                      side: BorderSide(
                          color: AdminUiColors.error.withValues(alpha: 0.4)),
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

  Widget _pagination(int totalPages) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: _page > 1 ? () => setState(() => _page--) : null,
            child: Text('matieres.prev'.tr()),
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
            child: Text('matieres.next'.tr()),
          ),
        ],
      ),
    );
  }
}
