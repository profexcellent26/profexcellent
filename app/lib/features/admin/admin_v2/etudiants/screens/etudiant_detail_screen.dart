import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class EtudiantDetailScreen extends StatefulWidget {
  const EtudiantDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<EtudiantDetailScreen> createState() => _EtudiantDetailScreenState();
}

class _EtudiantDetailScreenState extends State<EtudiantDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 4, vsync: this);
  final _repo = EtudiantsV2Repository();
  Map<String, dynamic>? _data;
  bool _loading = true;
  List<Map<String, dynamic>> _paiements = [];
  List<Map<String, dynamic>> _presences = [];
  List<Map<String, dynamic>> _rapports = [];
  bool _loadingSub = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await _repo.detail(widget.id);
    if (!mounted) return;
    setState(() {
      _data = data;
      _loading = false;
    });
    await _loadTabs();
  }

  List<Map<String, dynamic>> _parseItems(Map<String, dynamic> res) {
    final d = res['data'];
    if (d is List) {
      return d.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    if (d is Map) {
      for (final k in ['items', 'paiements', 'presences', 'rapports']) {
        final x = d[k];
        if (x is List) {
          return x.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        }
      }
    }
    return [];
  }

  Future<void> _loadTabs() async {
    setState(() => _loadingSub = true);
    try {
      final p = await _repo.etudiantPaiements(widget.id);
      final pr = await _repo.etudiantPresences(widget.id);
      final r = await _repo.etudiantRapports(widget.id);
      _paiements = _parseItems(p);
      _presences = _parseItems(pr);
      _rapports = _parseItems(r);
    } catch (_) {}
    if (mounted) setState(() => _loadingSub = false);
  }

  double get _tauxPresence {
    if (_presences.isEmpty) return 0;
    var ok = 0;
    for (final p in _presences) {
      final s = '${p['statut'] ?? ''}'.toLowerCase();
      if (s == 'present' || s == 'présent' || s == 'presente') ok++;
    }
    return (ok / _presences.length) * 100;
  }

  String _initials(String displayName) {
    final t = displayName.trim();
    if (t.isEmpty) return '?';
    final p = t.split(RegExp(r'\s+'));
    if (p.length >= 2 && p[0].isNotEmpty && p[1].isNotEmpty) {
      return '${p[0][0]}${p[1][0]}'.toUpperCase();
    }
    return t[0].toUpperCase();
  }

  Future<void> _openMarkPartiSheet() async {
    final motifCtrl = TextEditingController(text: 'autre');
    final dateCtrl = TextEditingController(
        text: DateTime.now().toIso8601String().split('T').first);
    final soldeCtrl = TextEditingController(text: '0');
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.md,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProfTextField(
                label: 'etudiants.partis.motif'.tr(), controller: motifCtrl),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
                label: 'etudiants.partis.date_depart'.tr(),
                controller: dateCtrl),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
                label: 'etudiants.partis.solde_final'.tr(),
                controller: soldeCtrl),
            const SizedBox(height: AppSpacing.md),
            ProfButton(
              label: 'etudiants.partis.marquer'.tr(),
              onPressed: () async {
                final router = GoRouter.of(context);
                final ok = await showDialog<bool>(
                      context: ctx,
                      builder: (dCtx) => AlertDialog(
                        title: Text('app.confirm'.tr()),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(dCtx, false),
                              child: Text('app.cancel'.tr())),
                          TextButton(
                              onPressed: () => Navigator.pop(dCtx, true),
                              child: Text('app.confirm'.tr())),
                        ],
                      ),
                    ) ??
                    false;
                if (!ok) return;
                await _repo.marquerParti(widget.id, {
                  'motif_depart': motifCtrl.text.trim(),
                  'date_depart': dateCtrl.text.trim(),
                  'solde_final': double.tryParse(soldeCtrl.text) ?? 0,
                });
                if (!context.mounted) return;
                Navigator.pop(ctx);
                router.go('/admin/etudiants/partis');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Column(
        children: [
          Expanded(
            child: ProfSkeletonLoader(variant: ProfSkeletonVariant.profile),
          ),
        ],
      );
    }
    final etu = (_data?['data'] as Map?)?['etudiant'] as Map?;
    if (etu == null) {
      return Column(
        children: [
          Expanded(
            child: AdminErrorState(
              title: 'app.error.generic'.tr(),
              subtitle: 'admin_v2.etudiants.empty_subtitle'.tr(),
              onRetry: _load,
            ),
          ),
        ],
      );
    }
    final name = '${etu['nom'] ?? ''} ${etu['prenom'] ?? ''}'.trim().isEmpty
        ? '${etu['nom_prenom'] ?? '-'}'
        : '${etu['nom'] ?? ''} ${etu['prenom'] ?? ''}'.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.etudiant_detail',
          showRefresh: true,
          onRefresh: _load,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.students',
              path: '/admin/etudiants',
            ),
            AdminBreadcrumbItem(rawLabel: name),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, AdminUiSpacing.md),
          child: AdminMaxWidthBody(
            child: Container(
              padding: const EdgeInsets.all(AdminUiSpacing.lg),
              decoration: BoxDecoration(
                color: AdminUiColors.bgCard,
                borderRadius: BorderRadius.circular(AdminUiRadius.lg),
                border: Border.all(color: AdminUiColors.border),
                boxShadow: AdminUiShadows.card,
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth > 720;
                  final initials = _initials(name);
                  final st = '${etu['status'] ?? etu['statut'] ?? 'actif'}';
                  return wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: AdminUiColors.primaryLight,
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: AdminUiColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: AdminUiSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AdminUiColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      Chip(
                                        label: Text(
                                          '${etu['numero_etudiant'] ?? '-'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        backgroundColor:
                                            AdminUiColors.primaryLight,
                                        side: const BorderSide(
                                          color: AdminUiColors.primary,
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          '${etu['niveau_scolaire'] ?? etu['niveau_nom'] ?? '-'}',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            AdminStatusBadge(status: st),
                            const SizedBox(width: AdminUiSpacing.sm),
                            FilledButton.icon(
                              onPressed: () => context.go(
                                '/admin/etudiants/${widget.id}/edit',
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(
                                'admin_ui.etudiant_detail.edit_profile'.tr(),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _openMarkPartiSheet,
                              icon: const Icon(Icons.person_off_outlined),
                              label: Text('etudiants.partis.marquer'.tr()),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 36,
                                  backgroundColor: AdminUiColors.primaryLight,
                                  child: Text(
                                    initials,
                                    style: const TextStyle(
                                      color: AdminUiColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AdminUiSpacing.md),
                                Expanded(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AdminUiSpacing.sm),
                            AdminStatusBadge(status: st),
                            const SizedBox(height: AdminUiSpacing.sm),
                            FilledButton.icon(
                              onPressed: () => context.go(
                                '/admin/etudiants/${widget.id}/edit',
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 18),
                              label: Text(
                                'admin_ui.etudiant_detail.edit_profile'.tr(),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: _openMarkPartiSheet,
                              icon: const Icon(Icons.person_off_outlined),
                              label: Text('etudiants.partis.marquer'.tr()),
                            ),
                          ],
                        );
                },
              ),
            ),
          ),
        ),
        Material(
          color: AdminUiColors.bgCard,
          child: TabBar(
            controller: _tab,
            labelColor: AdminUiColors.primary,
            unselectedLabelColor: AdminUiColors.textSecondary,
            indicatorColor: AdminUiColors.primary,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            tabs: [
              Tab(text: 'admin_ui.etudiant_detail.tab_profil'.tr()),
              Tab(text: 'admin_ui.etudiant_detail.tab_paiements'.tr()),
              Tab(text: 'admin_ui.etudiant_detail.tab_presences'.tr()),
              Tab(text: 'admin_ui.etudiant_detail.tab_rapports'.tr()),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _ProfilTab(
                etu: Map<String, dynamic>.from(etu),
                onEdit: () => context.go('/admin/etudiants/${widget.id}/edit'),
              ),
              _loadingSub
                  ? const ProfSkeletonLoader(
                      variant: ProfSkeletonVariant.listItem,
                    )
                  : _PaiementsTab(
                      rows: _paiements,
                      etudiantId: widget.id,
                    ),
              _loadingSub
                  ? const ProfSkeletonLoader(
                      variant: ProfSkeletonVariant.listItem,
                    )
                  : _PresencesTab(
                      rows: _presences,
                      taux: _tauxPresence,
                    ),
              _loadingSub
                  ? const ProfSkeletonLoader(
                      variant: ProfSkeletonVariant.listItem,
                    )
                  : _RapportsTab(rows: _rapports),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfilTab extends StatelessWidget {
  const _ProfilTab({
    required this.etu,
    required this.onEdit,
  });
  final Map<String, dynamic> etu;
  final VoidCallback onEdit;

  Widget _cell(String k, String v) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AdminUiColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k,
                style: const TextStyle(
                    fontSize: 12, color: AdminUiColors.sectionLabel)),
            const SizedBox(height: 4),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: LayoutBuilder(
            builder: (context, c) {
              final wide = c.maxWidth > 640;
              Widget row2(String a, String av, String b, String bv) {
                if (!wide) {
                  return Column(
                    children: [
                      _cell(a, av),
                      const SizedBox(height: 8),
                      _cell(b, bv),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _cell(a, av)),
                    const SizedBox(width: 12),
                    Expanded(child: _cell(b, bv)),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  row2(
                    'admin_ui.etudiant_detail.numero'.tr(),
                    '${etu['numero_etudiant'] ?? '-'}',
                    'admin_ui.etudiant_detail.date_inscription'.tr(),
                    '${etu['date_inscription'] ?? '-'}',
                  ),
                  const SizedBox(height: 8),
                  row2(
                    'admin_v2.etudiants.niveau'.tr(),
                    '${etu['niveau_nom'] ?? etu['niveau'] ?? '-'}',
                    'admin_v2.etudiants.groupe'.tr(),
                    '${etu['groupe_nom'] ?? etu['groupe'] ?? '-'}',
                  ),
                  const SizedBox(height: 8),
                  row2(
                    'admin_ui.etudiant_detail.type_cours'.tr(),
                    '${etu['type_cours'] ?? '-'}',
                    'admin_v2.etudiants.pack'.tr(),
                    '${etu['pack_nom'] ?? etu['pack'] ?? '-'}',
                  ),
                  const SizedBox(height: 8),
                  row2(
                    'admin_ui.etudiant_detail.frais'.tr(),
                    '${etu['frais_inscription'] ?? '-'}',
                    'admin_ui.etudiant_detail.mensuel'.tr(),
                    '${etu['montant_mensuel'] ?? '-'}',
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: Text('admin_ui.etudiant_detail.edit_profile'.tr()),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PaiementsTab extends StatelessWidget {
  const _PaiementsTab({
    required this.rows,
    required this.etudiantId,
  });
  final List<Map<String, dynamic>> rows;
  final String etudiantId;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton.icon(
            onPressed: () => context.go('/admin/paiements/$etudiantId/new'),
            icon: const Icon(Icons.add, size: 20),
            label: Text('admin_ui.etudiant_detail.add_payment'.tr()),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AdminDataTable(
              columns: [
                AdminDataColumn(
                  labelKey: 'admin_ui.etudiant_detail.col_mois',
                  cellBuilder: (_, row, __) =>
                      Text('${row['mois'] ?? row['periode'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.paiements.col_du',
                  cellBuilder: (_, row, __) =>
                      Text('${row['montant_du'] ?? row['du'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.paiements.col_paid',
                  cellBuilder: (_, row, __) =>
                      Text('${row['montant_paye'] ?? row['paye'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.table.col_status',
                  cellBuilder: (_, row, __) =>
                      AdminStatusBadge(status: '${row['statut'] ?? 'attente'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.etudiant_detail.col_date',
                  cellBuilder: (_, row, __) =>
                      Text('${row['date_paiement'] ?? row['date'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.table.col_action',
                  width: 100,
                  cellBuilder: (_, row, __) => IconButton(
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 20),
                    onPressed: () {},
                    tooltip: 'admin_ui.actions.pdf'.tr(),
                  ),
                ),
              ],
              rows: rows,
            ),
          ),
        ],
      ),
    );
  }
}

class _PresencesTab extends StatelessWidget {
  const _PresencesTab({required this.rows, required this.taux});
  final List<Map<String, dynamic>> rows;
  final double taux;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SizedBox(
                height: 72,
                width: 72,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: taux / 100,
                      strokeWidth: 8,
                      backgroundColor: AdminUiColors.border,
                      color: AdminUiColors.primary,
                    ),
                    Center(
                      child: Text(
                        '${taux.toStringAsFixed(0)}%',
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text('admin_ui.etudiant_detail.taux_presence'.tr()),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AdminDataTable(
              columns: [
                AdminDataColumn(
                  labelKey: 'admin_ui.etudiant_detail.col_date',
                  cellBuilder: (_, row, __) => Text('${row['date'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.etudiant_detail.col_seance',
                  cellBuilder: (_, row, __) =>
                      Text('${row['seance_label'] ?? row['seance'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.seances.col_subject',
                  cellBuilder: (_, row, __) =>
                      Text('${row['matiere_nom'] ?? row['matiere'] ?? '-'}'),
                ),
                AdminDataColumn(
                  labelKey: 'admin_ui.table.col_status',
                  cellBuilder: (_, row, __) {
                    final s = '${row['statut'] ?? ''}'.toLowerCase();
                    final emoji = s.contains('abs')
                        ? '🔴'
                        : (s.contains('retard') ? '🟡' : '🟢');
                    return Text('$emoji ${row['statut'] ?? '-'}');
                  },
                ),
              ],
              rows: rows,
            ),
          ),
        ],
      ),
    );
  }
}

class _RapportsTab extends StatelessWidget {
  const _RapportsTab({required this.rows});
  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: AdminDataTable(
        columns: [
          AdminDataColumn(
            labelKey: 'admin_ui.etudiant_detail.col_periode',
            cellBuilder: (_, row, __) => Text('${row['periode'] ?? '-'}'),
          ),
          AdminDataColumn(
            labelKey: 'admin_ui.seances.col_teacher',
            cellBuilder: (_, row, __) =>
                Text('${row['enseignant_nom'] ?? row['enseignant'] ?? '-'}'),
          ),
          AdminDataColumn(
            labelKey: 'admin_ui.etudiant_detail.col_date',
            cellBuilder: (_, row, __) =>
                Text('${row['date'] ?? row['created_at'] ?? '-'}'),
          ),
          AdminDataColumn(
            labelKey: 'admin_ui.table.col_action',
            width: 120,
            cellBuilder: (_, row, __) => AdminTableIconActions(
              onView: () {},
              onPdf: () {},
            ),
          ),
        ],
        rows: rows,
      ),
    );
  }
}
