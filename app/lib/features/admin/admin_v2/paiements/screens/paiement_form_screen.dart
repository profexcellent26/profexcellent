import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/paiements_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_section_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_v2_form_shell.dart';

class PaiementFormScreen extends StatefulWidget {
  const PaiementFormScreen({super.key, this.etudiantId});
  final String? etudiantId;

  @override
  State<PaiementFormScreen> createState() => _PaiementFormScreenState();
}

class _PaiementFormScreenState extends State<PaiementFormScreen> {
  final _du = TextEditingController(text: '0');
  final _paye = TextEditingController(text: '0');
  final _notes = TextEditingController();
  final _repo = PaiementsV2Repository();
  final _etuRepo = EtudiantsV2Repository();
  bool _saving = false;
  List<Map<String, dynamic>> _etudiants = [];
  int? _etudiantIdVal;
  int _mois = DateTime.now().month;
  int _annee = DateTime.now().year;
  DateTime _datePaiement = DateTime.now();
  String _mode = 'Espèces';

  @override
  void initState() {
    super.initState();
    final p = widget.etudiantId;
    if (p != null && p != '0') {
      _etudiantIdVal = int.tryParse(p);
    }
    _loadEtudiants();
  }

  Future<void> _loadEtudiants() async {
    try {
      final data = await _etuRepo.list(query: {'per_page': 200, 'page': 1});
      final raw = data['data'];
      _etudiants = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
      if (mounted) setState(() {});
    } catch (_) {}
  }

  String _statutPreview() {
    final du = double.tryParse(_du.text) ?? 0;
    final py = double.tryParse(_paye.text) ?? 0;
    if (py <= 0) return 'admin_ui.paiements.preview_retard'.tr();
    if (py >= du) return 'admin_ui.paiements.preview_paid'.tr();
    if (py > 0) return 'admin_ui.paiements.preview_partial'.tr();
    return 'admin_ui.paiements.preview_retard'.tr();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.etudiantId == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.paiements',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.monthly_payments',
              path: '/admin/paiements',
            ),
            AdminBreadcrumbItem(
              labelKey: isNew
                  ? 'admin_ui.breadcrumb.new'
                  : 'admin_ui.breadcrumb.edit',
            ),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, AdminUiSpacing.lg),
            child: AdminMaxWidthBody(
              maxWidth: kAdminV2FormMaxWidth,
              child: AdminV2FormCard(
                builder: (context, wide) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AdminSectionHeader(
                      titleKey: 'admin_ui.paiements.section_student',
                      icon: Icons.person_outline,
                    ),
                    if (_etudiants.isNotEmpty)
                      DropdownButtonFormField<int>(
                        key: ValueKey('etu_$_etudiantIdVal'),
                        initialValue: _etudiantIdVal,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.student'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        items: _etudiants
                            .map(
                              (e) => DropdownMenuItem<int>(
                                value: (e['id'] as num?)?.toInt(),
                                child: Text(
                                  '${e['nom'] ?? ''} ${e['prenom'] ?? ''} (${e['numero_etudiant'] ?? ''})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _etudiantIdVal = v),
                      ),
                    AdminSectionHeader(
                      titleKey: 'admin_ui.paiements.section_period',
                      icon: Icons.calendar_month_outlined,
                    ),
                    adminV2FormGrid2(
                      wide: wide,
                      a: DropdownButtonFormField<int>(
                        key: ValueKey('mois_$_mois'),
                        initialValue: _mois,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.filter_month'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1}'),
                          ),
                        ),
                        onChanged: (v) => setState(() => _mois = v ?? 1),
                      ),
                      b: DropdownButtonFormField<int>(
                        key: ValueKey('an_$_annee'),
                        initialValue: _annee,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.filter_year'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        items: [
                          for (var y = DateTime.now().year - 1;
                              y <= DateTime.now().year + 1;
                              y++)
                            DropdownMenuItem(
                              value: y,
                              child: Text('$y'),
                            ),
                        ],
                        onChanged: (v) => setState(() => _annee = v ?? _annee),
                      ),
                    ),
                    const SizedBox(height: AdminUiSpacing.md),
                    adminV2FormGrid2(
                      wide: wide,
                      a: TextFormField(
                        controller: _du,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'admin_v2.paiements.montant_du'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      b: TextFormField(
                        controller: _paye,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'admin_v2.paiements.montant_paye'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    AdminSectionHeader(
                      titleKey: 'admin_ui.paiements.section_payment',
                      icon: Icons.payments_outlined,
                    ),
                    adminV2FormGrid2(
                      wide: wide,
                      a: DropdownButtonFormField<String>(
                        key: ValueKey('mode_$_mode'),
                        initialValue: _mode,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.mode'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                        ),
                        items: ['Espèces', 'Carte', 'Virement', 'Chèque']
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(m),
                              ),
                            )
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _mode = v ?? 'Espèces'),
                      ),
                      b: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.date_pay'.tr(),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(AdminUiRadius.md),
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.calendar_today_outlined),
                            onPressed: () async {
                              final d = await showDatePicker(
                                context: context,
                                initialDate: _datePaiement,
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2100),
                                locale: context.locale,
                              );
                              if (d != null) {
                                setState(() => _datePaiement = d);
                              }
                            },
                          ),
                        ),
                        child: InkWell(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: context,
                              initialDate: _datePaiement,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                              locale: context.locale,
                            );
                            if (d != null) {
                              setState(() => _datePaiement = d);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              DateFormat('yyyy-MM-dd').format(_datePaiement),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AdminUiSpacing.sm),
                    Text(
                      '${'admin_ui.paiements.status_preview'.tr()} ${_statutPreview()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: AdminUiColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AdminUiSpacing.md),
                    TextFormField(
                      controller: _notes,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'admin_ui.paiements.notes'.tr(),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AdminUiRadius.md),
                        ),
                      ),
                    ),
                    const SizedBox(height: AdminUiSpacing.xl),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => context.pop(),
                          child: Text('admin_ui.form.cancel'.tr()),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: _saving || _etudiantIdVal == null
                                ? null
                                : () async {
                                    setState(() => _saving = true);
                                    try {
                                      await _repo.create({
                                        'etudiant_id': _etudiantIdVal,
                                        'mois': _mois,
                                        'annee': _annee,
                                        'montant_du':
                                            double.tryParse(_du.text) ?? 0,
                                        'montant_paye':
                                            double.tryParse(_paye.text) ?? 0,
                                        'date_paiement':
                                            DateFormat('yyyy-MM-dd')
                                                .format(_datePaiement),
                                        'mode_paiement': _mode,
                                        'notes': _notes.text.trim(),
                                      });
                                      if (context.mounted) {
                                        context.go('/admin/paiements');
                                      }
                                    } finally {
                                      if (mounted) {
                                        setState(() => _saving = false);
                                      }
                                    }
                                  },
                            child: Text(
                              'admin_ui.paiements.save_print'.tr(),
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
      ],
    );
  }
}
