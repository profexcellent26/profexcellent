import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_section_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_v2_form_shell.dart';
import 'package:profexcellent/locator.dart';

class EtudiantFormScreen extends StatefulWidget {
  const EtudiantFormScreen({super.key, this.etudiantId});
  final String? etudiantId;

  @override
  State<EtudiantFormScreen> createState() => _EtudiantFormScreenState();
}

class _EtudiantFormScreenState extends State<EtudiantFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nomFamille = TextEditingController();
  final _prenom = TextEditingController();
  final _parent = TextEditingController();
  final _repo = EtudiantsV2Repository();
  final _api = locator<ProfSchoolApiClient>();
  final _fraisIns = TextEditingController(text: '0');
  final _mensuel = TextEditingController(text: '0');
  DateTime _dateInscription = DateTime.now();
  String _phoneE164 = '';
  bool _saving = false;
  bool _loadingEdit = false;
  List<Map<String, dynamic>> _niveaux = [];
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> _groupes = [];
  List<Map<String, dynamic>> _packs = [];
  int? _niveauId;
  int? _groupeId;
  int? _packId;

  /// Une matière principale (liste déroulante, conforme à la maquette).
  int? _matiereId;
  int? _groupeFiliereMatiereId;
  String _typeCours = 'presentiel';

  static const _typeKeys = [
    'presentiel',
    'distance',
    'domicile',
    'individuel',
    'groupe',
    'live',
  ];

  static const _groupeFiliereKeywords = <String>[
    'Mathématiques',
    'Physique',
    'SVT',
    'Arabe',
    'Français',
    'Anglais',
    'Philosophie',
    'Islamique',
    'sociales',
    'Médecine',
    'Ingénierie',
    'Pharmacie',
    'Agriculture',
    'électrique',
    'Économie',
    'Biologie',
    'Physique',
    'Chimie',
    'Autre',
    'Finance',
  ];

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadSources();
    if (widget.etudiantId != null) {
      await _loadEtudiant();
    }
  }

  Future<void> _loadEtudiant() async {
    setState(() => _loadingEdit = true);
    try {
      final res = await _repo.detail(widget.etudiantId!);
      final data = res['data'] as Map?;
      final etu = data?['etudiant'] as Map?;
      if (etu == null) return;
      _nomFamille.text = '${etu['nom'] ?? ''}'.trim();
      _prenom.text = '${etu['prenom'] ?? ''}'.trim();
      _parent.text = '${etu['nom_prenom_parent'] ?? etu['parent'] ?? ''}';
      _phoneE164 = '${etu['telephone'] ?? ''}'.trim();
      final di = etu['date_inscription'];
      if (di != null) {
        _dateInscription =
            DateTime.tryParse('$di'.split('T').first) ?? DateTime.now();
      }
      _niveauId = (etu['niveau_scolaire_id'] as num?)?.toInt();
      final niveauLibelle = '${etu['niveau_scolaire'] ?? ''}'.trim();
      if (_niveauId == null && niveauLibelle.isNotEmpty) {
        for (final n in _niveaux) {
          if ('${n['nom_fr']}' == niveauLibelle) {
            _niveauId = (n['id'] as num?)?.toInt();
            break;
          }
        }
      }
      _groupeId = (etu['groupe_id'] as num?)?.toInt();
      _packId = (etu['pack_id'] as num?)?.toInt();
      _typeCours = '${etu['type_cours'] ?? 'presentiel'}';
      _fraisIns.text = '${etu['frais_inscription'] ?? 0}';
      _mensuel.text = '${etu['montant_mensuel'] ?? 0}';
      _matiereId = null;
      final mids = etu['matiere_ids'];
      if (mids is List && mids.isNotEmpty) {
        _matiereId = (mids.first as num).toInt();
      } else {
        final ml = data?['matieres'] as List?;
        if (ml != null && ml.isNotEmpty) {
          final first = ml.first;
          if (first is Map && first['id'] != null) {
            _matiereId = (first['id'] as num).toInt();
          }
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingEdit = false);
  }

  Future<void> _loadSources() async {
    final n = await _api.get('/v2/niveaux');
    final m = await _api.get('/v2/matieres');
    final g = await _api.get('/v2/groupes');
    final p = await _api.get('/v2/packs');
    _niveaux = parseProfSchoolDataList(n.data, 'niveaux') ?? [];
    _matieres = parseProfSchoolDataList(m.data, 'matieres') ?? [];
    _groupes = parseProfSchoolDataList(g.data) ?? [];
    final pData = p.data is Map ? (p.data as Map)['data'] : null;
    final pRaw = pData is Map
        ? (pData['packs'] as List?)
        : (pData is List ? pData : null);
    _packs =
        pRaw?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];
    if (mounted) setState(() {});
  }

  Map<String, dynamic>? get _niveauSel =>
      _niveaux.cast<Map<String, dynamic>?>().firstWhere(
            (n) => (n?['id'] as num?)?.toInt() == _niveauId,
            orElse: () => null,
          );

  List<Map<String, dynamic>> get _matieresFiltrees {
    final ng = (_niveauSel?['groupe'] ?? '').toString();
    if (ng.isEmpty) return [];
    return _matieres
        .where((m) => (m['niveau_group'] ?? '').toString() == ng)
        .toList();
  }

  bool _categorieMatiereOkForNiveau(String niveauGroupe, String? categorie) {
    final c = (categorie ?? '').toLowerCase();
    switch (niveauGroupe) {
      case 'primaire':
      case 'college':
        return c == 'litteraire' || c == 'sciences';
      case 'lycee':
        return c == 'litteraire' ||
            c == 'sciences' ||
            c == 'economie' ||
            c == 'autre';
      case 'universite':
        return true;
      default:
        return true;
    }
  }

  List<Map<String, dynamic>> get _matiereChoices {
    final ng = (_niveauSel?['groupe'] ?? '').toString();
    return _matieresFiltrees
        .where(
          (m) => _categorieMatiereOkForNiveau(ng, m['categorie']?.toString()),
        )
        .toList();
  }

  int? get _effectiveMatiereId {
    if (_matiereId == null) return null;
    final ok = _matiereChoices.any(
      (m) => (m['id'] as num?)?.toInt() == _matiereId,
    );
    return ok ? _matiereId : null;
  }

  List<DropdownMenuItem<int>> _groupeFiliereItems() {
    final opts = <Map<String, dynamic>>[];
    for (final kw in _groupeFiliereKeywords) {
      Map<String, dynamic>? pick;
      for (final m in _matieres) {
        final nom = '${m['nom']}'.toLowerCase();
        if (nom.contains(kw.toLowerCase())) {
          pick = m;
          break;
        }
      }
      if (pick != null) {
        final pid = pick['id'];
        if (!opts.any((e) => e['id'] == pid)) {
          opts.add(pick);
        }
      }
    }
    if (opts.isEmpty) {
      return _matieres
          .map(
            (m) => DropdownMenuItem<int>(
              value: (m['id'] as num?)?.toInt(),
              child: Text('${m['nom']}', overflow: TextOverflow.ellipsis),
            ),
          )
          .where((e) => e.value != null)
          .toList();
    }
    return opts
        .map(
          (m) => DropdownMenuItem<int>(
            value: (m['id'] as num?)?.toInt(),
            child: Text('${m['nom']}', overflow: TextOverflow.ellipsis),
          ),
        )
        .where((e) => e.value != null)
        .toList();
  }

  List<Map<String, dynamic>> get _groupesFiltres {
    if (_niveauId == null) return [];
    return _groupes.where((g) {
      final nid = (g['niveau_scolaire_id'] as num?)?.toInt();
      if (nid != null) return nid == _niveauId;
      final ngN = (_niveauSel?['groupe'] ?? '').toString();
      return (g['niveau_group'] ?? '').toString() == ngN;
    }).toList();
  }

  /// Grouped labels (sections + lycée tronc / bac) + optional Arabic subtitle per row.
  List<DropdownMenuItem<int>> _niveauDropdownItems(BuildContext context) {
    var headerSeq = 0;
    int nextHeaderValue() => --headerSeq;

    final items = <DropdownMenuItem<int>>[];
    String? lastGroupe;
    int? lastSub;

    DropdownMenuItem<int> header(String text) {
      return DropdownMenuItem<int>(
        value: nextHeaderValue(),
        enabled: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AdminUiColors.sidebarNavy,
                ),
          ),
        ),
      );
    }

    String? titleForGroupe(String g) {
      switch (g) {
        case 'primaire':
          return 'admin_v2.etudiants.niveau_section_primaire'.tr();
        case 'college':
          return 'admin_v2.etudiants.niveau_section_college'.tr();
        case 'lycee':
          return 'admin_v2.etudiants.niveau_section_secondaire'.tr();
        case 'universite':
          return 'admin_v2.etudiants.niveau_section_superieur'.tr();
        default:
          return null;
      }
    }

    String titleForLyceeSub(int s) {
      switch (s) {
        case 1:
          return 'admin_v2.etudiants.niveau_section_tronc'.tr();
        case 2:
          return 'admin_v2.etudiants.niveau_section_bac1'.tr();
        case 3:
          return 'admin_v2.etudiants.niveau_section_bac2'.tr();
        default:
          return '';
      }
    }

    for (final n in _niveaux) {
      final g = (n['groupe'] ?? '').toString();
      if (g != lastGroupe) {
        lastGroupe = g;
        lastSub = null;
        final t = titleForGroupe(g);
        if (t != null) {
          items.add(header(t));
        }
      }
      if (g == 'lycee') {
        final sub = (n['subsection'] as num?)?.toInt();
        if (sub != null && sub != lastSub) {
          lastSub = sub;
          final st = titleForLyceeSub(sub);
          if (st.isNotEmpty) {
            items.add(header(st));
          }
        }
      }
      final id = (n['id'] as num?)?.toInt();
      if (id == null) continue;
      final nf = '${n['nom_fr'] ?? ''}';
      final na = '${n['nom_ar'] ?? ''}'.trim();
      items.add(
        DropdownMenuItem<int>(
          value: id,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(nf),
              if (na.isNotEmpty)
                Text(
                  na,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    color: Theme.of(context).hintColor,
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return items;
  }

  int? get _effectiveNiveauId {
    final ids = _niveaux
        .map((n) => (n['id'] as num?)?.toInt())
        .whereType<int>()
        .toSet();
    if (_niveauId != null && ids.contains(_niveauId)) {
      return _niveauId;
    }
    return null;
  }

  String get _previewNumero {
    final year = DateTime.now().year;
    return 'PE-$year-XXX';
  }

  @override
  void dispose() {
    _nomFamille.dispose();
    _prenom.dispose();
    _parent.dispose();
    _fraisIns.dispose();
    _mensuel.dispose();
    super.dispose();
  }

  Future<void> _pickDateInscription() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateInscription,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: context.locale,
    );
    if (picked != null) {
      setState(() => _dateInscription = picked);
    }
  }

  String get _dateInscriptionStr =>
      _dateInscription.toIso8601String().split('T').first;

  Widget _typeCoursDropdown() {
    return DropdownButtonFormField<String>(
      key: ValueKey('type_cours_$_typeCours'),
      value: _typeCours,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'admin_ui.etudiant_form.type_cours'.tr(),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
        ),
      ),
      items: _typeKeys
          .map(
            (k) => DropdownMenuItem<String>(
              value: k,
              child: Text('admin_ui.etudiant_form.type_$k'.tr()),
            ),
          )
          .toList(),
      onChanged: (v) => setState(() {
        _typeCours = v ?? 'presentiel';
        if (_typeCours != 'groupe') {
          _groupeFiliereMatiereId = null;
        }
      }),
    );
  }

  List<int> _matiereIdsPayload() {
    final out = <int>{
      if (_effectiveMatiereId != null) _effectiveMatiereId!,
      if (_typeCours == 'groupe' && _groupeFiliereMatiereId != null)
        _groupeFiliereMatiereId!,
    };
    return out.toList();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.etudiantId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: isNew
              ? 'admin_ui.shell.etudiant_new'
              : 'admin_ui.shell.etudiant_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.students',
              path: '/admin/etudiants',
            ),
            AdminBreadcrumbItem(
              labelKey: isNew
                  ? 'admin_ui.breadcrumb.new_student'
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
                    maxWidth: kAdminV2FormMaxWidth,
                    child: Form(
                      key: _form,
                      child: AdminV2FormCard(
                        builder: (context, wide) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AdminSectionHeader(
                              titleKey:
                                  'admin_ui.etudiant_form.section_personal',
                              icon: Icons.person_outline,
                            ),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Chip(
                                backgroundColor: AdminUiColors.primaryLight,
                                side: const BorderSide(
                                    color: AdminUiColors.primary),
                                label: Text(
                                  'admin_ui.etudiant_form.preview_numero'
                                      .tr(namedArgs: {
                                    'num': _previewNumero,
                                  }),
                                  style: const TextStyle(
                                    color: AdminUiColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: ProfTextField(
                                controller: _nomFamille,
                                label:
                                    'admin_ui.etudiant_form.nom_famille'.tr(),
                              ),
                              b: ProfTextField(
                                controller: _prenom,
                                label: 'admin_ui.etudiant_form.prenom'.tr(),
                                validator: (v) {
                                  if (v == null || v.trim().length < 2) {
                                    return 'admin_ui.etudiant_form.prenom_error'
                                        .tr();
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: IntlPhoneField(
                                key: ValueKey('etu_phone_${widget.etudiantId}'),
                                initialCountryCode: 'MA',
                                languageCode: Localizations.localeOf(context)
                                    .languageCode,
                                invalidNumberMessage:
                                    'admin_ui.etudiant_form.phone_invalid'.tr(),
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.etudiant_form.telephone'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                onChanged: (phone) {
                                  _phoneE164 = phone.completeNumber;
                                },
                              ),
                              b: ProfTextField(
                                controller: _parent,
                                label: 'admin_ui.etudiant_form.nom_parent'.tr(),
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: InputDecorator(
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.etudiant_form.date_inscription'
                                          .tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                  suffixIcon: IconButton(
                                    icon: const Icon(
                                        Icons.calendar_today_outlined),
                                    onPressed: _pickDateInscription,
                                  ),
                                ),
                                child: InkWell(
                                  onTap: _pickDateInscription,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 12),
                                    child: Text(
                                      _dateInscriptionStr,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              b: _typeCoursDropdown(),
                            ),
                            if (_typeCours == 'groupe') ...[
                              const SizedBox(height: AdminUiSpacing.md),
                              DropdownButtonFormField<int>(
                                value: _groupeFiliereMatiereId,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.etudiant_form.groupe_filiere'
                                          .tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: _groupeFiliereItems(),
                                onChanged: (v) =>
                                    setState(() => _groupeFiliereMatiereId = v),
                              ),
                            ],
                            AdminSectionHeader(
                              titleKey: 'admin_ui.etudiant_form.section_school',
                              icon: Icons.school_outlined,
                            ),
                            adminV2FormGrid2(
                              wide: wide,
                              a: DropdownButtonFormField<int>(
                                key: ValueKey('niveau_$_niveauId'),
                                value: _effectiveNiveauId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.etudiants.niveau'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: _niveauDropdownItems(context),
                                onChanged: (v) {
                                  if (v == null || v <= 0) return;
                                  setState(() {
                                    _niveauId = v;
                                    _groupeId = null;
                                    _matiereId = null;
                                  });
                                },
                              ),
                              b: DropdownButtonFormField<int?>(
                                key: ValueKey(
                                    'mat_${_niveauId}_$_effectiveMatiereId'),
                                value: _effectiveMatiereId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText:
                                      'admin_ui.etudiant_form.matieres'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'admin_ui.etudiant_form.matiere_none'
                                          .tr(),
                                    ),
                                  ),
                                  ..._matiereChoices.map(
                                    (m) {
                                      final id =
                                          (m['id'] as num?)?.toInt() ?? 0;
                                      return DropdownMenuItem<int?>(
                                        value: id,
                                        child: Text(
                                          '${m['nom']}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                                onChanged: _matiereChoices.isEmpty
                                    ? null
                                    : (v) => setState(
                                          () => _matiereId = v,
                                        ),
                              ),
                            ),
                            if (_niveauId != null && _matiereChoices.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'admin_ui.etudiant_form.matieres_hint'.tr(),
                                  style: TextStyle(
                                    color: Theme.of(context).hintColor,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: DropdownButtonFormField<int>(
                                key: ValueKey('groupe_${_niveauId}_$_groupeId'),
                                value: _groupeId,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.etudiants.groupe'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: _groupesFiltres
                                    .map(
                                      (g) => DropdownMenuItem<int>(
                                        value: (g['id'] as num?)?.toInt(),
                                        child: Text('${g['nom']}'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() => _groupeId = v),
                              ),
                              b: DropdownButtonFormField<int>(
                                key: ValueKey('pack_$_packId'),
                                value: _packId,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.etudiants.pack'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: _packs
                                    .map(
                                      (p) => DropdownMenuItem<int>(
                                        value: (p['id'] as num?)?.toInt(),
                                        child: Text('${p['nom']}'),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (v) => setState(() => _packId = v),
                              ),
                            ),
                            AdminSectionHeader(
                              titleKey:
                                  'admin_ui.etudiant_form.section_financial',
                              icon: Icons.payments_outlined,
                            ),
                            adminV2FormGrid2(
                              wide: wide,
                              a: ProfTextField(
                                controller: _fraisIns,
                                label: 'admin_ui.etudiant_form.frais'.tr(),
                                keyboardType: TextInputType.number,
                                suffix: Text(
                                  'admin_ui.etudiant_form.mad_suffix'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AdminUiColors.textSecondary,
                                  ),
                                ),
                              ),
                              b: ProfTextField(
                                controller: _mensuel,
                                label: 'admin_ui.etudiant_form.mensuel'.tr(),
                                keyboardType: TextInputType.number,
                                suffix: Text(
                                  'admin_ui.etudiant_form.mad_suffix'.tr(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AdminUiColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.xl),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => context.go('/admin/etudiants'),
                                  child: Text('admin_ui.form.cancel'.tr()),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    onPressed: _saving
                                        ? null
                                        : () async {
                                            if (!_form.currentState!
                                                .validate()) {
                                              return;
                                            }
                                            if (_phoneE164.trim().length < 8) {
                                              ScaffoldMessenger.of(context)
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
                                            setState(() => _saving = true);
                                            final payload = {
                                              'nom_prenom':
                                                  '${_nomFamille.text.trim()} ${_prenom.text.trim()}'
                                                      .trim(),
                                              'nom_prenom_parent':
                                                  _parent.text.trim(),
                                              'telephone': _phoneE164.trim(),
                                              'niveau_scolaire_id':
                                                  _niveauId ?? 1,
                                              'matiere_ids':
                                                  _matiereIdsPayload(),
                                              'date_inscription':
                                                  _dateInscriptionStr,
                                              'frais_inscription':
                                                  double.tryParse(
                                                          _fraisIns.text) ??
                                                      0,
                                              'montant_mensuel':
                                                  double.tryParse(
                                                          _mensuel.text) ??
                                                      0,
                                              'type_cours': _typeCours,
                                              'groupe_id': _groupeId,
                                              'pack_id': _packId,
                                            };
                                            try {
                                              if (widget.etudiantId == null) {
                                                await _repo.create(payload);
                                              } else {
                                                await _repo.update(
                                                  widget.etudiantId!,
                                                  payload,
                                                );
                                              }
                                              if (context.mounted) {
                                                context.go('/admin/etudiants');
                                              }
                                            } finally {
                                              if (mounted) {
                                                setState(() => _saving = false);
                                              }
                                            }
                                          },
                                    child: Text(
                                      _saving
                                          ? 'app.loading'.tr()
                                          : (isNew
                                              ? 'admin_ui.etudiant_form.create_student_account'
                                                  .tr()
                                              : 'admin_ui.form.save'.tr()),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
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
