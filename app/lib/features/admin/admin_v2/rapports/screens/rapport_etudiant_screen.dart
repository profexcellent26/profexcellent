import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/rapports_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/rapports_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_rich_text_field.dart';

class RapportEtudiantScreen extends StatefulWidget {
  const RapportEtudiantScreen({super.key, this.etudiantId});
  final String? etudiantId;

  @override
  State<RapportEtudiantScreen> createState() => _RapportEtudiantScreenState();
}

class _RapportEtudiantScreenState extends State<RapportEtudiantScreen> {
  final _repo = RapportsV2Repository();
  final _etuRepo = EtudiantsV2Repository();
  late QuillController _commentCtrl;
  late QuillController _recoCtrl;
  Map<String, dynamic>? _etu;
  bool _loadingEtu = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _commentCtrl = QuillController.basic();
    _recoCtrl = QuillController.basic();
    final id = widget.etudiantId;
    if (id != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await context.read<RapportsV2Provider>().load(id);
        await _loadEtudiant(id);
      });
    }
  }

  Future<void> _loadEtudiant(String id) async {
    setState(() => _loadingEtu = true);
    try {
      final d = await _etuRepo.detail(id);
      final etu = (d['data'] as Map?)?['etudiant'] as Map?;
      if (etu != null && mounted) {
        setState(() => _etu = Map<String, dynamic>.from(etu));
      }
    } catch (_) {}
    if (mounted) setState(() => _loadingEtu = false);
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    _recoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<RapportsV2Provider>();
    final id = widget.etudiantId ?? '1';
    final name = _etu == null
        ? '—'
        : '${_etu!['nom'] ?? ''} ${_etu!['prenom'] ?? ''}'.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.rapport.title_student',
          showRefresh: false,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.rapports',
              path: '/admin/rapports',
            ),
            if (name != '—')
              AdminBreadcrumbItem(rawLabel: name)
            else
              const AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.edit'),
          ],
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 920),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_loadingEtu)
                      const LinearProgressIndicator()
                    else if (_etu != null)
                      ProfCard(
                        child: Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          children: [
                            _kv('admin_ui.rapport.nom'.tr(), name),
                            _kv(
                              'admin_v2.etudiants.niveau'.tr(),
                              '${_etu!['niveau_nom'] ?? '-'}',
                            ),
                            _kv(
                              'admin_v2.etudiants.groupe'.tr(),
                              '${_etu!['groupe_nom'] ?? '-'}',
                            ),
                            _kv(
                              'admin_ui.rapport.periode'.tr(),
                              '${DateTime.now().month}/${DateTime.now().year}',
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 12),
                    ProfCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'admin_ui.rapport.stat_presence'.tr(namedArgs: {
                                'p': '${_etu?['taux_presence_mois'] ?? '—'}',
                              }),
                            ),
                          ),
                          AdminStatusBadge(
                            status: '${_etu?['paiement_statut'] ?? 'attente'}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AdminRichTextField(
                      controller: _commentCtrl,
                      label: 'admin_v2.rapports.commentaire'.tr(),
                      minHeight: 160,
                    ),
                    const SizedBox(height: 16),
                    AdminRichTextField(
                      controller: _recoCtrl,
                      label: 'admin_v2.rapports.recommandations'.tr(),
                      minHeight: 160,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {},
                            child: Text('admin_ui.rapport.preview_pdf'.tr()),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () {},
                            child: Text('admin_ui.rapport.download_pdf'.tr()),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() => _saving = true);
                              try {
                                await _repo.createEtudiant(id, {
                                  'periode':
                                      '${DateTime.now().month}/${DateTime.now().year}',
                                  'contenu_markdown':
                                      _commentCtrl.document.toPlainText(),
                                  'commentaire_prof':
                                      _commentCtrl.document.toPlainText(),
                                  'recommandations':
                                      _recoCtrl.document.toPlainText(),
                                });
                                await prov.load(id);
                                if (prov.items.isNotEmpty) {
                                  await _repo
                                      .envoyer('${prov.items.first['id']}');
                                }
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      'admin_ui.rapport.sent_ok'.tr(),
                                    ),
                                  ),
                                );
                              } finally {
                                if (mounted) {
                                  setState(() => _saving = false);
                                }
                              }
                            },
                      icon: const Icon(Icons.campaign_outlined),
                      label: Text('admin_ui.rapport.send_student'.tr()),
                    ),
                    const SizedBox(height: 24),
                    if (prov.loading)
                      const LinearProgressIndicator()
                    else if (prov.items.isEmpty)
                      AdminEmptyState(
                        icon: Icons.description_outlined,
                        title: 'admin_v2.rapports.empty_title'.tr(),
                        subtitle: 'admin_v2.rapports.empty_subtitle'.tr(),
                      )
                    else
                      AdminDataTable(
                        columns: [
                          AdminDataColumn(
                            labelKey: 'admin_ui.etudiant_detail.col_periode',
                            cellBuilder: (_, row, __) =>
                                Text('${row['periode']}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_status',
                            cellBuilder: (_, row, __) => Text(
                              row['envoye'] == 1
                                  ? 'admin_v2.rapports.sent'.tr()
                                  : 'admin_v2.rapports.not_sent'.tr(),
                            ),
                          ),
                        ],
                        rows: prov.items
                            .map((e) => Map<String, dynamic>.from(e))
                            .toList(),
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

  Widget _kv(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k,
            style: const TextStyle(
                fontSize: 11, color: AdminUiColors.sectionLabel)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
