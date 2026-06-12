import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/locator.dart';

class _AssignRow {
  int? niveauId;
  int? matiereId;
}

class EnseignantFormScreen extends StatefulWidget {
  const EnseignantFormScreen({super.key, this.enseignantId});
  final String? enseignantId;

  @override
  State<EnseignantFormScreen> createState() => _EnseignantFormScreenState();
}

class _EnseignantFormScreenState extends State<EnseignantFormScreen> {
  static const double _fieldRadius = 20;

  final _form = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _prenom = TextEditingController();
  final _email = TextEditingController();
  final _specialite = TextEditingController();
  final _salaire = TextEditingController(text: '0');
  final _repo = EnseignantsV2Repository();
  final _api = locator<ProfSchoolApiClient>();
  final _picker = ImagePicker();

  /// URL après upload (aucun champ texte affiché).
  String _photoUrl = '';

  final List<_AssignRow> _assignRows = [_AssignRow()];

  bool _saving = false;
  bool _loadingEdit = false;
  bool _uploadingPhoto = false;
  List<Map<String, dynamic>> _niveaux = [];
  List<Map<String, dynamic>> _matieres = [];
  String _phoneE164 = '';
  String _contrat = '';
  String _salaireMode = 'mensuel';

  static const _contratKeys = ['cdi', 'cdd', 'vacataire', 'freelance'];
  static const int _maxAssignRows = 3;

  InputDecorationTheme get _denseFieldTheme => InputDecorationTheme(
        filled: true,
        fillColor: AdminUiColors.surfaceMuted,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: const BorderSide(color: AdminUiColors.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide: const BorderSide(color: AdminUiColors.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
          borderSide:
              const BorderSide(color: AdminUiColors.primary, width: 1.5),
        ),
      );

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadSources();
    if (widget.enseignantId != null) {
      await _loadEnseignant();
    }
  }

  Future<void> _loadEnseignant() async {
    setState(() => _loadingEdit = true);
    try {
      final res = await _repo.detail(widget.enseignantId!);
      final data = res['data'];
      if (data is! Map) return;
      final ens = data['enseignant'] as Map?;
      if (ens == null) return;
      _nom.text = '${ens['nom'] ?? ''}'.trim();
      _prenom.text = '${ens['prenom'] ?? ''}'.trim();
      _email.text = '${ens['email'] ?? ''}';
      _phoneE164 = '${ens['telephone'] ?? ''}'.trim();
      _photoUrl = '${ens['photo'] ?? ''}'.trim();
      _specialite.text = '${ens['specialite'] ?? ''}';
      _salaire.text = '${ens['salaire'] ?? 0}';
      _contrat = '${ens['contrat_type'] ?? ''}'.trim();
      final sm = '${ens['salaire_mode'] ?? 'mensuel'}'.trim().toLowerCase();
      _salaireMode = sm == 'horaire' ? 'horaire' : 'mensuel';

      _assignRows.clear();
      final assign = data['assignations'];
      final pairs = <List<int>>[];
      if (assign is List) {
        for (final a in assign) {
          if (a is! Map) continue;
          final mid = (a['matiere_id'] as num?)?.toInt();
          final nid = (a['niveau_id'] as num?)?.toInt();
          if (mid == null || mid < 1 || nid == null || nid < 1) continue;
          pairs.add([nid, mid]);
        }
      }
      pairs.sort((a, b) {
        final oa = _niveauOrdre(a[0]).compareTo(_niveauOrdre(b[0]));
        if (oa != 0) return oa;
        return a[1].compareTo(b[1]);
      });
      for (final p in pairs.take(_maxAssignRows)) {
        _assignRows.add(
          _AssignRow()
            ..niveauId = p[0]
            ..matiereId = p[1],
        );
      }
      if (_assignRows.isEmpty) {
        _assignRows.add(_AssignRow());
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingEdit = false);
  }

  int _niveauOrdre(int id) {
    for (final n in _niveaux) {
      if ((n['id'] as num?)?.toInt() == id) {
        return (n['ordre'] as num?)?.toInt() ?? 0;
      }
    }
    return 9999;
  }

  Map<String, dynamic>? _niveauById(int? id) {
    if (id == null) return null;
    for (final n in _niveaux) {
      if ((n['id'] as num?)?.toInt() == id) {
        return n;
      }
    }
    return null;
  }

  List<Map<String, dynamic>> _matieresForNiveau(int? niveauId) {
    final nv = _niveauById(niveauId);
    if (nv == null) return [];
    final g = '${nv['groupe'] ?? ''}';
    if (g.isEmpty) return [];
    return _matieres.where((m) => '${m['niveau_group'] ?? ''}' == g).toList();
  }

  void _syncMatiereWithNiveau(_AssignRow row) {
    final allowed = _matieresForNiveau(row.niveauId)
        .map((m) => (m['id'] as num?)?.toInt() ?? 0)
        .where((id) => id > 0)
        .toSet();
    if (row.matiereId != null && !allowed.contains(row.matiereId)) {
      row.matiereId = null;
    }
  }

  Future<void> _loadSources() async {
    try {
      final n = await _api.get('/v2/niveaux');
      final m = await _api.get('/v2/matieres');
      _niveaux = parseProfSchoolDataList(n.data, 'niveaux') ?? [];
      _matieres = parseProfSchoolDataList(m.data, 'matieres') ?? [];
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _pickPhoto() async {
    final x = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 88,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    setState(() => _uploadingPhoto = true);
    try {
      final url = await _repo.uploadProfilePhoto(bytes, x.name);
      if (url != null && mounted) {
        setState(() => _photoUrl = url);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.generic'.tr())),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.generic'.tr())),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  List<Map<String, dynamic>> _assignationPayload() {
    final out = <Map<String, dynamic>>[];
    for (final row in _assignRows) {
      final nid = row.niveauId;
      final mid = row.matiereId;
      if (nid == null || nid < 1 || mid == null || mid < 1) continue;
      out.add({
        'niveau_id': nid,
        'matiere_ids': [mid],
      });
    }
    return out;
  }

  Widget _grid2(bool wide, Widget a, Widget b) {
    if (!wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          a,
          const SizedBox(height: 14),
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

  Widget _photoHeader() {
    final url = _photoUrl;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AdminUiColors.borderStrong, width: 2),
          ),
          child: ClipOval(
            child: url.isEmpty
                ? CircleAvatar(
                    radius: 44,
                    backgroundColor: AdminUiColors.primaryLight,
                    child: Icon(
                      Icons.person_rounded,
                      size: 48,
                      color: AdminUiColors.primary,
                    ),
                  )
                : Image.network(
                    url,
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => CircleAvatar(
                      radius: 44,
                      backgroundColor: AdminUiColors.primaryLight,
                      child: Icon(
                        Icons.person_rounded,
                        size: 48,
                        color: AdminUiColors.primary,
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(_fieldRadius),
            ),
          ),
          onPressed: _uploadingPhoto ? null : _pickPhoto,
          icon: _uploadingPhoto
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_a_photo_outlined, size: 20),
          label: Text('admin_ui.enseignant_form.add_photo'.tr()),
        ),
      ],
    );
  }

  Widget _buildContratDropdown() {
    return DropdownButtonFormField<String>(
      key: ValueKey('contrat_$_contrat'),
      value: _contrat.isEmpty ? '' : _contrat,
      decoration: InputDecoration(
        labelText: 'admin_ui.enseignant_form.contrat'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
        ),
      ),
      items: [
        DropdownMenuItem<String>(
          value: '',
          child: Text('admin_ui.enseignant_form.contrat_none'.tr()),
        ),
        ..._contratKeys.map(
          (k) => DropdownMenuItem<String>(
            value: k,
            child: Text('admin_ui.enseignant_form.contrat_$k'.tr()),
          ),
        ),
      ],
      onChanged: (v) => setState(() => _contrat = v ?? ''),
    );
  }

  Widget _buildSalaireModeRow(bool wide) {
    final salaireField = ProfTextField(
      controller: _salaire,
      label: 'admin_v2.enseignants.salaire'.tr(),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
    );

    final modeField = DropdownButtonFormField<String>(
      key: ValueKey('salaire_mode_$_salaireMode'),
      value: _salaireMode,
      decoration: InputDecoration(
        labelText: 'admin_ui.enseignant_form.salaire_mode'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
        ),
      ),
      items: [
        DropdownMenuItem(
          value: 'mensuel',
          child: Text('admin_ui.enseignant_form.salaire_mode_mensuel'.tr()),
        ),
        DropdownMenuItem(
          value: 'horaire',
          child: Text('admin_ui.enseignant_form.salaire_mode_horaire'.tr()),
        ),
      ],
      onChanged: (v) => setState(() => _salaireMode = v ?? 'mensuel'),
    );

    return _grid2(wide, salaireField, modeField);
  }

  Widget _assignRowWidget(int index, _AssignRow row, bool wide) {
    final matList = _matieresForNiveau(row.niveauId);
    final niveauItems = <DropdownMenuItem<int?>>[
      DropdownMenuItem<int?>(
        value: null,
        child: Text('admin_ui.enseignant_form.niveau_none'.tr()),
      ),
      ..._niveaux.map(
        (n) {
          final id = (n['id'] as num?)?.toInt() ?? 0;
          return DropdownMenuItem<int?>(
            value: id,
            child: Text('${n['nom_fr'] ?? id}'),
          );
        },
      ),
    ];

    final matiereItems = <DropdownMenuItem<int?>>[
      DropdownMenuItem<int?>(
        value: null,
        child: Text('admin_ui.enseignant_form.matiere_none'.tr()),
      ),
      ...matList.map(
        (m) {
          final id = (m['id'] as num?)?.toInt() ?? 0;
          return DropdownMenuItem<int?>(
            value: id,
            child: Text('${m['nom']}'),
          );
        },
      ),
    ];

    final niveauDropdown = DropdownButtonFormField<int?>(
      key: ValueKey('niv_${index}_${row.niveauId}'),
      value: row.niveauId,
      decoration: InputDecoration(
        labelText: 'admin_ui.enseignant_form.assign_niveau'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
        ),
      ),
      items: niveauItems,
      onChanged: (v) => setState(() {
        row.niveauId = v;
        _syncMatiereWithNiveau(row);
      }),
    );

    final matiereDropdown = DropdownButtonFormField<int?>(
      key: ValueKey('mat_${index}_${row.niveauId}_${row.matiereId}'),
      value: row.matiereId,
      decoration: InputDecoration(
        labelText: 'admin_ui.enseignant_form.assign_matiere'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(_fieldRadius),
        ),
      ),
      items: matiereItems,
      onChanged: row.niveauId == null
          ? null
          : (v) => setState(() => row.matiereId = v),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AdminUiSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'admin_ui.enseignant_form.assign_line'.tr(
                  namedArgs: {'n': '${index + 1}'},
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: AdminUiColors.textSecondary,
                ),
              ),
              if (_assignRows.length > 1) ...[
                const Spacer(),
                IconButton(
                  tooltip: 'admin_ui.enseignant_form.assign_row_remove'.tr(),
                  onPressed: () => setState(() {
                    _assignRows.removeAt(index);
                  }),
                  icon: const Icon(Icons.close, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
          const SizedBox(height: AdminUiSpacing.sm),
          _grid2(wide, niveauDropdown, matiereDropdown),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nom.dispose();
    _prenom.dispose();
    _email.dispose();
    _specialite.dispose();
    _salaire.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.enseignantId == null;
    final baseTheme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: isNew
              ? 'admin_ui.shell.enseignant_new'
              : 'admin_ui.shell.enseignant_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.nav.teachers_subjects',
              path: '/admin/enseignants',
            ),
            AdminBreadcrumbItem(
              labelKey: isNew
                  ? 'admin_ui.breadcrumb.new'
                  : 'admin_ui.breadcrumb.edit',
            ),
          ],
        ),
        Expanded(
          child: _loadingEdit
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
              : SingleChildScrollView(
                  padding:
                      const EdgeInsets.fromLTRB(20, 0, 20, AdminUiSpacing.lg),
                  child: AdminMaxWidthBody(
                    maxWidth: 720,
                    child: Theme(
                      data: baseTheme.copyWith(
                        inputDecorationTheme: _denseFieldTheme,
                      ),
                      child: Form(
                        key: _form,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AdminUiColors.bgCard,
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.xl),
                            border: Border.all(color: AdminUiColors.border),
                            boxShadow: AdminUiShadows.card,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AdminUiSpacing.xl,
                            vertical: AdminUiSpacing.lg + 8,
                          ),
                          child: LayoutBuilder(
                            builder: (context, c) {
                              final wide = c.maxWidth > 560;

                              final phoneField = IntlPhoneField(
                                key: ValueKey(
                                    'ens_phone_${widget.enseignantId}'),
                                initialCountryCode: 'MA',
                                languageCode: Localizations.localeOf(context)
                                    .languageCode,
                                invalidNumberMessage:
                                    'admin_ui.etudiant_form.phone_invalid'.tr(),
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.enseignant_form.phone_label'
                                          .tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(_fieldRadius),
                                  ),
                                ),
                                onChanged: (phone) {
                                  _phoneE164 = phone.completeNumber;
                                },
                              );

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Center(child: _photoHeader()),
                                  const SizedBox(height: AdminUiSpacing.md),
                                  Center(
                                    child: Text(
                                      'admin_ui.enseignant_form.section_profile'
                                          .tr(),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: AdminUiColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.lg),
                                  _grid2(
                                    wide,
                                    ProfTextField(
                                      controller: _nom,
                                      label:
                                          'admin_ui.enseignant_form.nom'.tr(),
                                      validator: (v) {
                                        if (v == null || v.trim().length < 1) {
                                          return 'admin_ui.enseignant_form.nom_error'
                                              .tr();
                                        }
                                        return null;
                                      },
                                    ),
                                    ProfTextField(
                                      controller: _prenom,
                                      label: 'admin_ui.enseignant_form.prenom'
                                          .tr(),
                                      validator: (v) {
                                        if (v == null || v.trim().length < 1) {
                                          return 'admin_ui.enseignant_form.prenom_error'
                                              .tr();
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.md),
                                  _grid2(
                                    wide,
                                    phoneField,
                                    ProfTextField(
                                      controller: _specialite,
                                      label: 'admin_v2.enseignants.specialite'
                                          .tr(),
                                    ),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.md),
                                  _grid2(
                                    wide,
                                    ProfTextField(
                                      controller: _email,
                                      label: 'auth.email'.tr(),
                                      keyboardType: TextInputType.emailAddress,
                                    ),
                                    _buildContratDropdown(),
                                  ),
                                  if (isNew) ...[
                                    const SizedBox(height: AdminUiSpacing.sm),
                                    Text(
                                      'admin_ui.enseignant_form.email_invite_hint'
                                          .tr(),
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Theme.of(context).hintColor,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: AdminUiSpacing.md),
                                  _buildSalaireModeRow(wide),
                                  const SizedBox(height: AdminUiSpacing.xl),
                                  Divider(
                                    height: 1,
                                    color: AdminUiColors.border
                                        .withValues(alpha: 0.9),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.lg),
                                  Center(
                                    child: Text(
                                      'admin_ui.enseignant_form.section_assign'
                                          .tr(),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w700,
                                        color: AdminUiColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: AdminUiSpacing.lg),
                                  for (var i = 0; i < _assignRows.length; i++)
                                    _assignRowWidget(i, _assignRows[i], wide),
                                  if (_assignRows.length < _maxAssignRows)
                                    Center(
                                      child: TextButton.icon(
                                        onPressed: () => setState(() {
                                          _assignRows.add(_AssignRow());
                                        }),
                                        icon: const Icon(Icons.add, size: 20),
                                        label: Text(
                                          'admin_ui.enseignant_form.assign_row_add'
                                              .tr(),
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: AdminUiSpacing.xl),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      _fieldRadius),
                                            ),
                                          ),
                                          onPressed: _saving
                                              ? null
                                              : () => context.go(
                                                    '/admin/enseignants',
                                                  ),
                                          child:
                                              Text('admin_ui.form.cancel'.tr()),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        flex: 2,
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 16),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      _fieldRadius),
                                            ),
                                          ),
                                          onPressed: _saving
                                              ? null
                                              : () async {
                                                  if (!_form.currentState!
                                                      .validate()) {
                                                    return;
                                                  }
                                                  if (_phoneE164.trim().length <
                                                      8) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        content: Text(
                                                          'admin_ui.etudiant_form.phone_invalid'
                                                              .tr(),
                                                        ),
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                  setState(
                                                      () => _saving = true);
                                                  final nomT = _nom.text.trim();
                                                  final prenomT =
                                                      _prenom.text.trim();
                                                  final payload = {
                                                    'nom': nomT,
                                                    'prenom': prenomT,
                                                    'nom_prenom':
                                                        '$nomT $prenomT'.trim(),
                                                    'email': _email.text.trim(),
                                                    'telephone':
                                                        _phoneE164.trim(),
                                                    'photo': _photoUrl,
                                                    'specialite':
                                                        _specialite.text.trim(),
                                                    'salaire': double.tryParse(
                                                          _salaire.text,
                                                        ) ??
                                                        0,
                                                    'salaire_mode':
                                                        _salaireMode,
                                                    'contrat_type': _contrat,
                                                    'assignation_rows':
                                                        _assignationPayload(),
                                                  };
                                                  try {
                                                    if (widget.enseignantId ==
                                                        null) {
                                                      await _repo
                                                          .create(payload);
                                                    } else {
                                                      await _repo.update(
                                                        widget.enseignantId!,
                                                        payload,
                                                      );
                                                    }
                                                    if (context.mounted) {
                                                      context.go(
                                                        '/admin/enseignants',
                                                      );
                                                    }
                                                  } catch (_) {
                                                    if (context.mounted) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        SnackBar(
                                                          content: Text(
                                                            'app.error.generic'
                                                                .tr(),
                                                          ),
                                                        ),
                                                      );
                                                    }
                                                  } finally {
                                                    if (mounted) {
                                                      setState(
                                                        () => _saving = false,
                                                      );
                                                    }
                                                  }
                                                },
                                          child: Text(
                                            _saving
                                                ? 'app.loading'.tr()
                                                : (isNew
                                                    ? 'admin_ui.enseignant_form.create'
                                                        .tr()
                                                    : 'admin_ui.form.save'
                                                        .tr()),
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
