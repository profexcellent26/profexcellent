import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_rich_text_field.dart';

/// Création / édition d’un plan (pack) — champs alignés sur Ready LMS + persistance API.
class PackFormScreen extends StatefulWidget {
  const PackFormScreen({super.key, this.packId});

  final String? packId;

  @override
  State<PackFormScreen> createState() => _PackFormScreenState();
}

class _PackFormScreenState extends State<PackFormScreen> {
  final _repo = PackV2Repository();
  final _formRepo = FormationV2Repository();
  final _nom = TextEditingController();
  final _prix = TextEditingController(text: '0');
  final _duree = TextEditingController(text: '1');
  final _durationDays = TextEditingController(text: '30');
  final _courseLimit = TextEditingController();
  late QuillController _descCtrl;
  String _niveau = 'primaire';
  String _categorie = 'mixte';
  String _planType = 'monthly';
  int? _formationCadreId;
  bool _isActive = true;
  bool _isFeatured = false;
  bool _saving = false;
  bool _loading = true;
  List<Map<String, dynamic>> _formations = [];
  final Set<int> _formationIds = {};
  final List<TextEditingController> _featureCtrls = [];
  static const _maxTitleLen = 60;
  static const _maxDescChars = 8000;

  bool get _isEdit => widget.packId != null;

  @override
  void initState() {
    super.initState();
    _descCtrl = QuillController.basic();
    _descCtrl.addListener(() => setState(() {}));
    _featureCtrls.add(TextEditingController());
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadFormations();
      if (widget.packId != null) {
        await _loadPack();
      } else if (mounted) {
        setState(() => _loading = false);
      }
    });
  }

  Future<void> _loadFormations() async {
    try {
      final data = await _formRepo.list(
        query: {'niveau_group': _niveau, 'per_page': 200, 'page': 1},
      );
      final raw = data['data'];
      List<Map<String, dynamic>> list = [];
      if (raw is Map && raw['formations'] is List) {
        list = (raw['formations'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      } else if (raw is List) {
        list = raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      if (mounted) {
        setState(() {
          _formations = list;
          _formationIds.removeWhere(
            (id) => !_formations.any((f) => (f['id'] as num?)?.toInt() == id),
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _loadPack() async {
    try {
      final data = await _repo.detail(widget.packId!);
      final inner = Map<String, dynamic>.from((data['data'] ?? {}) as Map);
      final pack = Map<String, dynamic>.from((inner['pack'] ?? {}) as Map);
      final forms = (inner['formations'] as List?) ?? [];
      final ids = <int>{};
      for (final f in forms) {
        final m = Map<String, dynamic>.from(f as Map);
        final id = (m['id'] as num?)?.toInt();
        if (id != null) ids.add(id);
      }
      _nom.text = '${pack['nom'] ?? ''}';
      _prix.text = '${pack['prix'] ?? 0}';
      _duree.text = '${pack['duree_heures'] ?? 1}';
      _durationDays.text = '${pack['duration_days'] ?? 30}';
      final cl = pack['course_limit'];
      _courseLimit.text = cl == null ? '' : '$cl';
      _niveau = '${pack['niveau_group'] ?? 'primaire'}';
      _categorie = '${pack['categorie'] ?? 'mixte'}';
      _planType = '${pack['plan_type'] ?? 'monthly'}';
      _isActive = pack['is_active'] == 1 || pack['is_active'] == true;
      _isFeatured = pack['is_featured'] == 1 || pack['is_featured'] == true;
      final fc = pack['formation_cadre_id'];
      _formationCadreId = fc == null ? null : (fc as num).toInt();

      final deltaRaw = pack['description_delta'];
      _descCtrl.dispose();
      if (deltaRaw != null && deltaRaw.toString().trim().startsWith('[')) {
        try {
          final doc = Document.fromJson(
            jsonDecode(deltaRaw.toString()) as List,
          );
          _descCtrl = QuillController(
            document: doc,
            selection: const TextSelection.collapsed(offset: 0),
          );
        } catch (_) {
          _descCtrl = QuillController.basic();
          _descCtrl.document.insert(0, '${pack['description'] ?? ''}');
        }
      } else {
        _descCtrl = QuillController.basic();
        final plain = '${pack['description'] ?? ''}';
        if (plain.isNotEmpty) {
          _descCtrl.document.insert(0, plain);
        }
      }
      _descCtrl.addListener(() => setState(() {}));

      for (final c in _featureCtrls) {
        c.dispose();
      }
      _featureCtrls.clear();
      final feats = pack['features'];
      if (feats is List && feats.isNotEmpty) {
        for (final x in feats) {
          final t = TextEditingController(text: '$x');
          _featureCtrls.add(t);
        }
      } else {
        _featureCtrls.add(TextEditingController());
      }

      if (mounted) {
        setState(() {
          _formationIds
            ..clear()
            ..addAll(ids);
          _loading = false;
        });
      }
      await _loadFormations();
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _prix.dispose();
    _duree.dispose();
    _durationDays.dispose();
    _courseLimit.dispose();
    _descCtrl.dispose();
    for (final c in _featureCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  int get _descLen => _descCtrl.document.toPlainText().trim().length;

  Map<String, dynamic> _payload() {
    final feats = _featureCtrls
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return {
      'nom': _nom.text.trim(),
      'niveau_group': _niveau,
      'categorie': _categorie,
      'prix': double.tryParse(_prix.text.replaceAll(',', '.')) ?? 0,
      'duree_heures': int.tryParse(_duree.text) ?? 0,
      'plan_type': _planType,
      'duration_days': int.tryParse(_durationDays.text) ?? 30,
      'course_limit': _courseLimit.text.trim().isEmpty
          ? null
          : int.tryParse(_courseLimit.text),
      'description': _descCtrl.document.toPlainText(),
      'description_delta': jsonEncode(_descCtrl.document.toDelta().toJson()),
      'features': feats,
      'is_active': _isActive,
      'is_featured': _isFeatured,
      'formation_cadre_id': _formationCadreId,
      'formations_ids': _formationIds.toList(),
    };
  }

  Future<void> _submit() async {
    if (_nom.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.plans.err_title'.tr())),
      );
      return;
    }
    if (_nom.text.trim().length > _maxTitleLen) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.plans.err_title_max'.tr())),
      );
      return;
    }
    if (_descLen > _maxDescChars) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.plans.err_desc_max'.tr())),
      );
      return;
    }
    final feats = _featureCtrls
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (feats.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.plans.err_features'.tr())),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _repo.update(widget.packId!, _payload());
      } else {
        await _repo.create(_payload());
      }
      if (mounted) context.go('/admin/packs');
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
    if (_loading) {
      return Column(
        children: [
          AdminPageHeader(
            titleKey: _isEdit
                ? 'admin_ui.shell.pack_edit'
                : 'admin_ui.shell.pack_new',
            showRefresh: false,
            breadcrumb: [
              const AdminBreadcrumbItem(
                labelKey: 'admin_ui.breadcrumb.dashboard',
                path: '/admin/dashboard',
              ),
              const AdminBreadcrumbItem(
                labelKey: 'admin_ui.plans.breadcrumb',
                path: '/admin/packs',
              ),
              AdminBreadcrumbItem(
                labelKey: _isEdit
                    ? 'admin_ui.breadcrumb.edit'
                    : 'admin_ui.breadcrumb.new',
              ),
            ],
          ),
          const Expanded(
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey:
              _isEdit ? 'admin_ui.shell.pack_edit' : 'admin_ui.shell.pack_new',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.plans.breadcrumb',
              path: '/admin/packs',
            ),
            AdminBreadcrumbItem(
              labelKey: _isEdit
                  ? 'admin_ui.breadcrumb.edit'
                  : 'admin_ui.breadcrumb.new',
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: AdminUiColors.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final wide = c.maxWidth > 720;
                        Widget grid2(Widget a, Widget b) {
                          if (!wide) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                a,
                                const SizedBox(height: 12),
                                b,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: a),
                              const SizedBox(width: 16),
                              Expanded(child: b),
                            ],
                          );
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            grid2(
                              DropdownButtonFormField<int?>(
                                key: ValueKey('formcadre_$_formationCadreId'),
                                initialValue: _formationCadreId,
                                decoration: InputDecoration(
                                  labelText: 'admin_ui.plans.field_course'.tr(),
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'admin_ui.plans.field_course_hint'.tr(),
                                    ),
                                  ),
                                  for (final f in _formations)
                                    DropdownMenuItem<int?>(
                                      value: (f['id'] as num?)?.toInt(),
                                      child: Text(
                                        '${f['titre_fr'] ?? f['titre'] ?? '-'}',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _formationCadreId = v),
                              ),
                              TextFormField(
                                controller: _nom,
                                maxLength: _maxTitleLen,
                                decoration: InputDecoration(
                                  labelText: 'admin_ui.plans.field_title'.tr(),
                                  counterText:
                                      '${_nom.text.length}/$_maxTitleLen',
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(height: 12),
                            grid2(
                              DropdownButtonFormField<String>(
                                key: ValueKey('plantype_$_planType'),
                                initialValue: _planType,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.plans.field_plan_type'.tr(),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: 'monthly',
                                    child: Text(
                                        'admin_ui.plans.type_monthly'.tr()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'yearly',
                                    child:
                                        Text('admin_ui.plans.type_yearly'.tr()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'quarterly',
                                    child: Text(
                                        'admin_ui.plans.type_quarterly'.tr()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'semester',
                                    child: Text(
                                        'admin_ui.plans.type_semester'.tr()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'lifetime',
                                    child: Text(
                                        'admin_ui.plans.type_lifetime'.tr()),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _planType = v ?? 'monthly'),
                              ),
                              DropdownButtonFormField<String>(
                                key: ValueKey('ng_$_niveau'),
                                initialValue: _niveau,
                                decoration: InputDecoration(
                                  labelText: 'admin_ui.packs.niveau_group'.tr(),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'primaire',
                                    child: Text('Primaire'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'college',
                                    child: Text('Collège'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'lycee',
                                    child: Text('Lycée'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'universite',
                                    child: Text('Université'),
                                  ),
                                ],
                                onChanged: (v) async {
                                  setState(() {
                                    _niveau = v ?? 'primaire';
                                    _formationIds.clear();
                                    _formationCadreId = null;
                                  });
                                  await _loadFormations();
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            grid2(
                              TextFormField(
                                controller: _durationDays,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.plans.field_duration_days'.tr(),
                                  helperText:
                                      'admin_ui.plans.hint_duration_days'.tr(),
                                ),
                              ),
                              TextFormField(
                                controller: _prix,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.packs.prix'.tr(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            grid2(
                              TextFormField(
                                controller: _courseLimit,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.plans.field_course_limit'.tr(),
                                ),
                              ),
                              TextFormField(
                                controller: _duree,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.packs.duree'.tr(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              key: ValueKey('catpack_$_categorie'),
                              initialValue: _categorie,
                              decoration: InputDecoration(
                                labelText: 'admin_ui.packs.field_category'.tr(),
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'litteraire',
                                  child: Text(
                                      'admin_ui.packs.cat_litteraire'.tr()),
                                ),
                                DropdownMenuItem(
                                  value: 'scientifique',
                                  child: Text(
                                      'admin_ui.packs.cat_scientifique'.tr()),
                                ),
                                DropdownMenuItem(
                                  value: 'mixte',
                                  child: Text('admin_ui.packs.cat_mixte'.tr()),
                                ),
                              ],
                              onChanged: (v) =>
                                  setState(() => _categorie = v ?? 'mixte'),
                            ),
                            const SizedBox(height: 16),
                            AdminRichTextField(
                              controller: _descCtrl,
                              label: '${'admin_v2.packs.description'.tr()} *',
                              minHeight: 200,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                'admin_ui.plans.char_count'.tr(namedArgs: {
                                  'n': '$_descLen',
                                  'max': '$_maxDescChars',
                                }),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _descLen > _maxDescChars
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF6B7280),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              '${'admin_ui.plans.features_label'.tr()} *',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            ...List.generate(_featureCtrls.length, (i) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: TextFormField(
                                        controller: _featureCtrls[i],
                                        decoration: InputDecoration(
                                          hintText:
                                              'admin_ui.plans.feature_hint'
                                                  .tr(),
                                          border: const OutlineInputBorder(),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: _featureCtrls.length <= 1
                                          ? null
                                          : () {
                                              setState(() {
                                                _featureCtrls[i].dispose();
                                                _featureCtrls.removeAt(i);
                                              });
                                            },
                                      icon: const Icon(
                                        Icons.close,
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilledButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _featureCtrls.add(TextEditingController());
                                  });
                                },
                                icon: const Icon(Icons.add, size: 20),
                                label: Text('admin_ui.plans.add_features'.tr()),
                              ),
                            ),
                            const SizedBox(height: 16),
                            CheckboxListTile(
                              value: _isActive,
                              onChanged: (v) =>
                                  setState(() => _isActive = v ?? true),
                              title: Text('admin_ui.plans.active_plan'.tr()),
                            ),
                            CheckboxListTile(
                              value: _isFeatured,
                              onChanged: (v) =>
                                  setState(() => _isFeatured = v ?? false),
                              title: Text('admin_ui.plans.is_featured'.tr()),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'admin_ui.packs.included_formations'.tr(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 8),
                            ..._formations.map((f) {
                              final id = (f['id'] as num?)?.toInt() ?? 0;
                              final thumb = '${f['thumbnail_url'] ?? ''}';
                              final titre =
                                  '${f['titre_fr'] ?? f['titre'] ?? '-'}';
                              final ens =
                                  '${f['enseignant_nom'] ?? f['enseignant'] ?? ''}';
                              return CheckboxListTile(
                                value: _formationIds.contains(id),
                                onChanged: (v) => setState(() {
                                  if (v == true) {
                                    _formationIds.add(id);
                                  } else {
                                    _formationIds.remove(id);
                                  }
                                }),
                                secondary: thumb.isNotEmpty
                                    ? Image.network(
                                        thumb,
                                        width: 48,
                                        height: 36,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.school_outlined),
                                      )
                                    : const Icon(Icons.school_outlined),
                                title: Text(titre),
                                subtitle: Text(ens),
                              );
                            }),
                            const SizedBox(height: 24),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => context.go('/admin/packs'),
                                  child: Text('admin_ui.form.cancel'.tr()),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _saving ? null : _submit,
                                    child: Text(
                                      _saving
                                          ? 'app.loading'.tr()
                                          : (_isEdit
                                              ? 'admin_ui.form.save'.tr()
                                              : 'admin_ui.plans.create'.tr()),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
