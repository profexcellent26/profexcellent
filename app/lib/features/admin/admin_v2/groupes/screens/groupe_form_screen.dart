import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/network/prof_school_api_client.dart';
import 'package:profexcellent/core/network/prof_school_api_parse.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_section_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_v2_form_shell.dart';
import 'package:profexcellent/locator.dart';

class GroupeFormScreen extends StatefulWidget {
  const GroupeFormScreen({super.key, this.groupeId});
  final String? groupeId;

  @override
  State<GroupeFormScreen> createState() => _GroupeFormScreenState();
}

class _GroupeFormScreenState extends State<GroupeFormScreen> {
  final _form = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _capacite = TextEditingController(text: '20');
  final _repo = GroupesV2Repository();
  final _enseignantsRepo = EnseignantsV2Repository();
  final _api = locator<ProfSchoolApiClient>();

  bool _saving = false;
  bool _loadingEdit = false;
  List<Map<String, dynamic>> _niveaux = [];
  List<Map<String, dynamic>> _matieres = [];
  List<Map<String, dynamic>> _enseignants = [];

  int? _niveauId;
  int? _matiereId;
  int? _enseignantId;
  String _typeCours = 'presentiel';
  DateTime _dateDebut = DateTime.now();
  DateTime? _dateFin;

  static const _typeKeys = [
    'presentiel',
    'distance',
    'domicile',
    'individuel',
    'groupe',
  ];

  @override
  void initState() {
    super.initState();
    _loadSources();
    if (widget.groupeId != null) {
      _loadGroupe();
    }
  }

  Future<void> _loadGroupe() async {
    setState(() => _loadingEdit = true);
    try {
      final res = await _repo.detail(widget.groupeId!);
      final data = res['data'];
      final g = data is Map ? data['groupe'] as Map? : null;
      if (g == null) return;
      _nom.text = '${g['nom'] ?? ''}';
      _niveauId = (g['niveau_id'] as num?)?.toInt();
      _matiereId = (g['matiere_id'] as num?)?.toInt();
      _enseignantId = (g['enseignant_id'] as num?)?.toInt();
      _typeCours = '${g['type_cours'] ?? 'presentiel'}';
      _capacite.text = '${g['capacite'] ?? 0}';
      final dd = g['date_debut'];
      if (dd != null && '$dd'.isNotEmpty) {
        _dateDebut =
            DateTime.tryParse('$dd'.split('T').first) ?? DateTime.now();
      }
      final df = g['date_fin'];
      if (df != null && '$df'.isNotEmpty) {
        _dateFin = DateTime.tryParse('$df'.split('T').first);
      } else {
        _dateFin = null;
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingEdit = false);
  }

  Future<void> _loadSources() async {
    try {
      final n = await _api.get('/v2/niveaux');
      final m = await _api.get('/v2/matieres');
      final e =
          await _enseignantsRepo.list(query: {'per_page': 100, 'page': 1});
      final eRaw = e['data'];
      _niveaux = parseProfSchoolDataList(n.data, 'niveaux') ?? [];
      _matieres = parseProfSchoolDataList(m.data, 'matieres') ?? [];
      _enseignants = eRaw is List
          ? eRaw.map((x) => Map<String, dynamic>.from(x as Map)).toList()
          : [];
    } catch (_) {}
    if (mounted) setState(() {});
  }

  List<Map<String, dynamic>> get _matieresFiltrees {
    if (_niveauId == null) return [];
    final nv = _niveaux.cast<Map<String, dynamic>?>().firstWhere(
          (n) => (n?['id'] as num?)?.toInt() == _niveauId,
          orElse: () => null,
        );
    final ng = (nv?['groupe'] ?? '').toString();
    if (ng.isEmpty) return [];
    return _matieres
        .where((m) => (m['niveau_group'] ?? '').toString() == ng)
        .toList();
  }

  String _dateStr(DateTime d) => d.toIso8601String().split('T').first;

  Future<void> _pickDate({required bool fin}) async {
    final initial = fin ? (_dateFin ?? _dateDebut) : _dateDebut;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: context.locale,
    );
    if (picked != null) {
      setState(() {
        if (fin) {
          _dateFin = picked;
        } else {
          _dateDebut = picked;
        }
      });
    }
  }

  Widget _typeCoursDropdown() {
    return DropdownButtonFormField<String>(
      key: ValueKey('tc_$_typeCours'),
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
              child: Text(
                'admin_ui.etudiant_form.type_$k'.tr(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: (v) => setState(() => _typeCours = v ?? 'presentiel'),
    );
  }

  Widget _dateField({
    required String label,
    required String valueStr,
    required VoidCallback onTap,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
        ),
        suffixIcon: IconButton(
          icon: const Icon(Icons.calendar_today_outlined),
          onPressed: onTap,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            valueStr,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _nom.dispose();
    _capacite.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.groupeId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: isNew
              ? 'admin_ui.shell.groupe_new'
              : 'admin_ui.shell.groupe_edit',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.nav.section_centre',
              path: '/admin/groupes',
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
                    maxWidth: kAdminV2FormMaxWidth,
                    child: Form(
                      key: _form,
                      child: AdminV2FormCard(
                        builder: (context, wide) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            AdminSectionHeader(
                              titleKey: 'admin_ui.groupe_form.section_info',
                              icon: Icons.groups_2_outlined,
                            ),
                            ProfTextField(
                              controller: _nom,
                              label: 'admin_ui.groupe_form.nom_groupe'.tr(),
                              validator: (v) {
                                if (v == null || v.trim().length < 2) {
                                  return 'admin_ui.groupe_form.nom_required'
                                      .tr();
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: DropdownButtonFormField<int?>(
                                key: ValueKey('niveau_$_niveauId'),
                                value: _niveauId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.groupes.niveau'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'admin_ui.groupe_form.niveau_none'.tr(),
                                    ),
                                  ),
                                  ..._niveaux.map(
                                    (n) => DropdownMenuItem<int?>(
                                      value: (n['id'] as num?)?.toInt(),
                                      child: Text('${n['nom_fr']}'),
                                    ),
                                  ),
                                ],
                                onChanged: (v) => setState(() {
                                  _niveauId = v;
                                  _matiereId = null;
                                }),
                              ),
                              b: DropdownButtonFormField<int?>(
                                key: ValueKey('matiere_$_matiereId'),
                                value: _matiereId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.groupes.matiere'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'admin_ui.groupe_form.matiere_none'.tr(),
                                    ),
                                  ),
                                  ..._matieresFiltrees.map(
                                    (m) => DropdownMenuItem<int?>(
                                      value: (m['id'] as num?)?.toInt(),
                                      child: Text('${m['nom']}'),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _matiereId = v),
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: DropdownButtonFormField<int?>(
                                key: ValueKey('ens_$_enseignantId'),
                                value: _enseignantId,
                                isExpanded: true,
                                decoration: InputDecoration(
                                  labelText: 'admin_v2.groupes.enseignant'.tr(),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AdminUiRadius.md),
                                  ),
                                ),
                                items: [
                                  DropdownMenuItem<int?>(
                                    value: null,
                                    child: Text(
                                      'admin_ui.groupe_form.enseignant_none'
                                          .tr(),
                                    ),
                                  ),
                                  ..._enseignants.map(
                                    (e) => DropdownMenuItem<int?>(
                                      value: (e['id'] as num?)?.toInt(),
                                      child: Text(
                                        '${e['nom'] ?? ''} ${e['prenom'] ?? ''}'
                                            .trim(),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _enseignantId = v),
                              ),
                              b: _typeCoursDropdown(),
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            ProfTextField(
                              controller: _capacite,
                              label:
                                  'admin_ui.groupe_form.capacite_groupe'.tr(),
                              keyboardType: TextInputType.number,
                            ),
                            const SizedBox(height: AdminUiSpacing.md),
                            adminV2FormGrid2(
                              wide: wide,
                              a: _dateField(
                                label: 'admin_ui.groupe_form.date_inscription'
                                    .tr(),
                                valueStr: _dateStr(_dateDebut),
                                onTap: () => _pickDate(fin: false),
                              ),
                              b: _dateField(
                                label: 'admin_ui.groupe_form.date_fin'.tr(),
                                valueStr: _dateFin != null
                                    ? _dateStr(_dateFin!)
                                    : '—',
                                onTap: () => _pickDate(fin: true),
                              ),
                            ),
                            const SizedBox(height: AdminUiSpacing.xl),
                            Row(
                              children: [
                                OutlinedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => context.go(
                                            '/admin/groupes',
                                          ),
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
                                            if (_niveauId == null) {
                                              ScaffoldMessenger.of(
                                                context,
                                              ).showSnackBar(
                                                SnackBar(
                                                  content: Text(
                                                    'admin_ui.groupe_form.niveau_required'
                                                        .tr(),
                                                  ),
                                                ),
                                              );
                                              return;
                                            }
                                            setState(() => _saving = true);
                                            final payload = <String, dynamic>{
                                              'nom': _nom.text.trim(),
                                              'niveau_id': _niveauId!,
                                              'type_cours': _typeCours,
                                              'capacite': int.tryParse(
                                                    _capacite.text.trim(),
                                                  ) ??
                                                  0,
                                              'date_debut':
                                                  _dateStr(_dateDebut),
                                              'date_fin': _dateFin != null
                                                  ? _dateStr(
                                                      _dateFin!,
                                                    )
                                                  : null,
                                            };
                                            if (_enseignantId != null) {
                                              payload['enseignant_id'] =
                                                  _enseignantId;
                                            }
                                            if (_matiereId != null) {
                                              payload['matiere_id'] =
                                                  _matiereId;
                                            }
                                            try {
                                              if (widget.groupeId == null) {
                                                await _repo.create(payload);
                                              } else {
                                                await _repo.update(
                                                  widget.groupeId!,
                                                  payload,
                                                );
                                              }
                                              if (context.mounted) {
                                                context.go(
                                                  '/admin/groupes',
                                                );
                                              }
                                            } catch (_) {
                                              if (context.mounted) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'app.error.generic'.tr(),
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
                                              ? 'admin_ui.groupe_form.create'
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
