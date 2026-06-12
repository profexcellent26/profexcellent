import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_rich_text_field.dart';
import 'package:profexcellent/locator.dart';

class CoursFormScreen extends StatefulWidget {
  const CoursFormScreen({super.key, this.coursId});

  final String? coursId;

  @override
  State<CoursFormScreen> createState() => _CoursFormScreenState();
}

class _CoursFormScreenState extends State<CoursFormScreen> {
  final _repo = FormationV2Repository();
  final _api = locator<ProfSchoolApiClient>();

  final _titre = TextEditingController();
  late QuillController _descCtrl;
  final _pct = TextEditingController(text: '0');
  final _places = TextEditingController(text: '20');
  final _prix = TextEditingController(text: '0');

  int? _enseignantId;
  int? _matiereId;
  int? _niveauId;
  String _statut = 'ouverte';
  DateTime? _dateDebut;
  DateTime? _dateFin;

  bool _loading = false;
  bool _saving = false;

  List<Map<String, dynamic>> _enseignants = [];
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> _niveaux = [];

  @override
  void initState() {
    super.initState();
    _descCtrl = QuillController.basic();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _loadRefs();
      if (widget.coursId != null) {
        await _loadCours();
      }
    });
  }

  Future<void> _loadRefs() async {
    try {
      final ens = await _api.get(
        '/v2/enseignants',
        queryParameters: {'page': 1, 'per_page': 200},
      );
      final mat = await _api.get('/v2/matieres');
      final niv = await _api.get('/v2/niveaux');
      setState(() {
        _enseignants = parseProfSchoolDataList(ens.data) ?? [];
        _matieres = parseProfSchoolDataList(mat.data, 'matieres') ?? [];
        _niveaux = parseProfSchoolDataList(niv.data, 'niveaux') ?? [];
      });
    } catch (_) {}
  }

  String _statutFromApi(String raw) {
    final s = raw.toLowerCase();
    if (s == 'publie' || s == 'brouillon') return 'ouverte';
    if (s == 'archive') return 'terminee';
    if (s == 'annulee') return 'annulee';
    if (s == 'terminee' || s == 'ouverte') return s;
    return 'ouverte';
  }

  DateTime? _parseDay(dynamic v) {
    if (v == null) return null;
    final s = '$v'.trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s.split(' ').first);
  }

  void _applyDescription(String? raw) {
    _descCtrl.dispose();
    final s = (raw ?? '').trim();
    if (s.isEmpty) {
      _descCtrl = QuillController.basic();
      return;
    }
    try {
      final j = jsonDecode(s);
      if (j is List) {
        _descCtrl = QuillController(
          document: Document.fromJson(j),
          selection: const TextSelection.collapsed(offset: 0),
        );
        return;
      }
    } catch (_) {}
    _descCtrl = QuillController.basic();
    if (s.isNotEmpty) {
      _descCtrl.document.insert(0, s);
    }
  }

  Future<void> _loadCours() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.detail(widget.coursId!);
      final raw = data['data'];
      if (raw is Map && raw['formation'] is Map) {
        final f = Map<String, dynamic>.from(raw['formation'] as Map);
        _titre.text = '${f['titre'] ?? ''}';
        _applyDescription('${f['description'] ?? ''}');
        _pct.text = '${f['pourcentage_enseignant'] ?? 0}';
        _places.text = '${f['max_etudiants'] ?? 20}';
        _prix.text = '${f['prix'] ?? 0}';
        _enseignantId = (f['enseignant_id'] as num?)?.toInt();
        _matiereId = (f['matiere_id'] as num?)?.toInt();
        _niveauId = (f['niveau_id'] as num?)?.toInt();
        _statut = _statutFromApi('${f['statut']}');
        _dateDebut = _parseDay(f['date_debut']);
        _dateFin = _parseDay(f['date_fin']);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _titre.dispose();
    _descCtrl.dispose();
    _pct.dispose();
    _places.dispose();
    _prix.dispose();
    super.dispose();
  }

  String _ymd(DateTime? d) {
    if (d == null) return '';
    return DateFormat('yyyy-MM-dd').format(d);
  }

  Future<void> _pickDate({required bool debut}) async {
    final initial = debut ? _dateDebut : _dateFin;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null) return;
    setState(() {
      if (debut) {
        _dateDebut = picked;
      } else {
        _dateFin = picked;
      }
    });
  }

  Future<void> _save() async {
    final titre = _titre.text.trim();
    if (titre.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.formations.title_required'.tr())),
      );
      return;
    }
    final plain = _descCtrl.document.toPlainText().trim();
    if (plain.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.cours.desc_required'.tr())),
      );
      return;
    }
    if (_enseignantId == null || _matiereId == null || _niveauId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.cours.refs_required'.tr())),
      );
      return;
    }

    final deltaJson = jsonEncode(_descCtrl.document.toDelta().toJson());
    setState(() => _saving = true);
    final payload = <String, dynamic>{
      'titre': titre,
      'description': deltaJson,
      'type': 'presentiel',
      'enseignant_id': _enseignantId,
      'matiere_id': _matiereId,
      'niveau_id': _niveauId,
      'prix': double.tryParse(_prix.text.replaceAll(',', '.')) ?? 0,
      'duree_heures': 0,
      'lien_live': '',
      'video_url': '',
      'thumbnail_url': '',
      'statut': _statut,
      'date_debut': _ymd(_dateDebut).isEmpty ? null : _ymd(_dateDebut),
      'date_fin': _ymd(_dateFin).isEmpty ? null : _ymd(_dateFin),
      'max_etudiants': int.tryParse(_places.text) ?? 20,
      'pourcentage_enseignant':
          double.tryParse(_pct.text.replaceAll(',', '.')) ?? 0,
    };
    try {
      if (widget.coursId == null) {
        await _repo.create(payload);
      } else {
        await _repo.update(widget.coursId!, payload);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.cours.saved_ok'.tr())),
        );
        context.go('/admin/cours');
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

  int? _safeId(
    int? current,
    List<Map<String, dynamic>> rows,
  ) {
    if (current == null) return null;
    final ok = rows.any((e) => (e['id'] as num).toInt() == current);
    return ok ? current : null;
  }

  Widget _responsivePair(bool wide, Widget left, Widget right) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          left,
          const SizedBox(height: AdminUiSpacing.md),
          right,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: AdminUiSpacing.md),
        Expanded(child: right),
      ],
    );
  }

  Widget _sectionTitle(String key) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 3,
            height: 20,
            decoration: BoxDecoration(
              color: AdminUiColors.primary,
              borderRadius: BorderRadius.circular(1.5),
            ),
          ),
          const SizedBox(width: AdminUiSpacing.sm),
          Expanded(
            child: Text(
              key.tr(),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: AdminUiColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateTile({
    required String labelKey,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    final fmt = value != null ? DateFormat.yMd().format(value) : '';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AdminUiRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelKey.tr(),
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 20),
        ),
        child: Text(fmt.isEmpty ? '—' : fmt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.coursId == null;
    final wide = MediaQuery.sizeOf(context).width >= 720;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey:
              isNew ? 'admin_ui.shell.cours_new' : 'admin_ui.shell.cours_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.courses',
              path: '/admin/cours',
            ),
            AdminBreadcrumbItem(
              labelKey: isNew
                  ? 'admin_ui.breadcrumb.new'
                  : 'admin_ui.breadcrumb.edit',
            ),
          ],
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _sectionTitle('admin_ui.cours.section_info'),
                          Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side:
                                  const BorderSide(color: AdminUiColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: _titre,
                                    decoration: InputDecoration(
                                      labelText:
                                          'admin_ui.cours.field_nom'.tr(),
                                    ),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.md),
                                  AdminRichTextField(
                                    controller: _descCtrl,
                                    label:
                                        'admin_ui.formations.description'.tr(),
                                    minHeight: 200,
                                  ),
                                  const SizedBox(height: AdminUiSpacing.md),
                                  _responsivePair(
                                    wide,
                                    DropdownButtonFormField<int>(
                                      key: ValueKey<String>(
                                        'ens_${_safeId(_enseignantId, _enseignants)}_${_enseignants.length}',
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.formations.teacher'.tr(),
                                      ),
                                      initialValue: _safeId(
                                        _enseignantId,
                                        _enseignants,
                                      ),
                                      items: [
                                        for (final e in _enseignants)
                                          DropdownMenuItem(
                                            value: (e['id'] as num).toInt(),
                                            child: Text(
                                              '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'
                                                  .trim(),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                      onChanged: (v) =>
                                          setState(() => _enseignantId = v),
                                    ),
                                    TextField(
                                      controller: _pct,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.cours.field_pct'.tr(),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  _responsivePair(
                                    wide,
                                    DropdownButtonFormField<int>(
                                      key: ValueKey<String>(
                                        'mat_${_safeId(_matiereId, _matieres)}_${_matieres.length}',
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.formations.subject'.tr(),
                                      ),
                                      initialValue:
                                          _safeId(_matiereId, _matieres),
                                      items: [
                                        for (final m in _matieres)
                                          DropdownMenuItem(
                                            value: (m['id'] as num).toInt(),
                                            child: Text(
                                              '${m['nom'] ?? m['nom_fr'] ?? m['id']}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                      onChanged: (v) =>
                                          setState(() => _matiereId = v),
                                    ),
                                    DropdownButtonFormField<int>(
                                      key: ValueKey<String>(
                                        'niv_${_safeId(_niveauId, _niveaux)}_${_niveaux.length}',
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.formations.level'.tr(),
                                      ),
                                      initialValue:
                                          _safeId(_niveauId, _niveaux),
                                      items: [
                                        for (final n in _niveaux)
                                          DropdownMenuItem(
                                            value: (n['id'] as num).toInt(),
                                            child: Text(
                                              '${n['nom_fr'] ?? n['nom'] ?? n['id']}',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                      ],
                                      onChanged: (v) =>
                                          setState(() => _niveauId = v),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          _sectionTitle('admin_ui.cours.section_plan'),
                          Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side:
                                  const BorderSide(color: AdminUiColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: wide
                                  ? Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: _dateTile(
                                            labelKey:
                                                'admin_ui.cours.field_date_debut',
                                            value: _dateDebut,
                                            onTap: () => _pickDate(debut: true),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: _dateTile(
                                            labelKey:
                                                'admin_ui.cours.field_date_fin',
                                            value: _dateFin,
                                            onTap: () =>
                                                _pickDate(debut: false),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        _dateTile(
                                          labelKey:
                                              'admin_ui.cours.field_date_debut',
                                          value: _dateDebut,
                                          onTap: () => _pickDate(debut: true),
                                        ),
                                        const SizedBox(height: 14),
                                        _dateTile(
                                          labelKey:
                                              'admin_ui.cours.field_date_fin',
                                          value: _dateFin,
                                          onTap: () => _pickDate(debut: false),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          _sectionTitle('admin_ui.cours.section_details'),
                          Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side:
                                  const BorderSide(color: AdminUiColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (wide)
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _places,
                                            keyboardType: TextInputType.number,
                                            decoration: InputDecoration(
                                              labelText:
                                                  'admin_ui.cours.field_places'
                                                      .tr(),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        Expanded(
                                          child: TextField(
                                            controller: _prix,
                                            keyboardType: const TextInputType
                                                .numberWithOptions(
                                              decimal: true,
                                            ),
                                            decoration: InputDecoration(
                                              labelText:
                                                  'admin_ui.cours.field_prix'
                                                      .tr(),
                                              suffixText: 'DH',
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  else ...[
                                    TextField(
                                      controller: _places,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.cours.field_places'.tr(),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    TextField(
                                      controller: _prix,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      decoration: InputDecoration(
                                        labelText:
                                            'admin_ui.cours.field_prix'.tr(),
                                        suffixText: 'DH',
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: AdminUiSpacing.md),
                                  DropdownButtonFormField<String>(
                                    key: ValueKey<String>('st_$_statut'),
                                    decoration: InputDecoration(
                                      labelText:
                                          'admin_ui.table.col_status'.tr(),
                                    ),
                                    initialValue: _statut,
                                    items: [
                                      DropdownMenuItem(
                                        value: 'ouverte',
                                        child: Text(
                                          'admin_ui.cours.status_ouverte'.tr(),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'terminee',
                                        child: Text(
                                          'admin_ui.cours.status_terminee'.tr(),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 'annulee',
                                        child: Text(
                                          'admin_ui.cours.status_annulee'.tr(),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _statut = v);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AdminUiSpacing.lg),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => context.go('/admin/cours'),
                                child: Text('admin_ui.form.cancel'.tr()),
                              ),
                              const SizedBox(width: 12),
                              FilledButton.icon(
                                onPressed: _saving ? null : _save,
                                icon: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Color(0xFFFFFFFF),
                                        ),
                                      )
                                    : const Icon(Icons.save_outlined, size: 20),
                                label: Text('admin_ui.form.save'.tr()),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
