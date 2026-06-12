import 'dart:convert';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/utils/export_file_handler.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/export_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/paie_enseignant_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_title.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/locator.dart';

class PaiementsListScreen extends StatefulWidget {
  const PaiementsListScreen({super.key});

  @override
  State<PaiementsListScreen> createState() => _PaiementsListScreenState();
}

class _PaiementsListScreenState extends State<PaiementsListScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PaieEnseignantV2Provider>().loadRapport();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  int _toInt(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  double _toDouble(dynamic v) {
    if (v == null) return 0;
    if (v is double) return v;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  String _money(dynamic v) {
    final n = _toDouble(v);
    return '${n.toStringAsFixed(n == n.roundToDouble() ? 0 : 2)} MAD';
  }

  Future<void> _exportCsv(PaieEnseignantV2Provider prov) async {
    final rows = prov.filtered;
    final header = [
      'Enseignant',
      'Période',
      'Heures',
      'Salaire brut',
      'Déductions',
      'Salaire net',
      'Statut',
    ];
    final lines = <String>[
      header.join(';'),
      for (final r in rows)
        [
          '"${(r['enseignant_nom'] ?? '').toString().replaceAll('"', '""')}"',
          '${prov.mois}/${prov.annee}',
          _toDouble(r['heures']).toString(),
          _toDouble(r['salaire_brut']).toString(),
          _toDouble(r['deductions']).toString(),
          _toDouble(r['salaire_net']).toString(),
          (r['statut'] ?? '').toString(),
        ].join(';'),
    ];
    final csv = '\uFEFF${lines.join('\n')}';
    await ExportFileHandler.saveOrShare(
      ExportFileResult(
        bytes: Uint8List.fromList(utf8.encode(csv)),
        filename: 'paies_${prov.mois}_${prov.annee}.csv',
        mimeType: 'text/csv; charset=utf-8',
      ),
    );
  }

  Future<void> _openGenererDialog(BuildContext context) async {
    final prov = context.read<PaieEnseignantV2Provider>();
    List<Map<String, dynamic>> teachers = [];
    try {
      final data = await locator<EnseignantsV2Repository>()
          .list(query: {'per_page': 200});
      final raw = data['data'];
      teachers = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
      return;
    }
    if (!context.mounted) return;
    int? ensId = teachers.isEmpty ? null : _toInt(teachers.first['id']);
    int m = prov.mois;
    int y = prov.annee;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.gestion_paie.dialog_generer_title'.tr()),
        content: StatefulBuilder(
          builder: (context, setLocal) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  value: ensId,
                  decoration: InputDecoration(
                    labelText: 'admin_ui.enseignants.col_teacher'.tr(),
                  ),
                  items: [
                    for (final t in teachers)
                      DropdownMenuItem(
                        value: _toInt(t['id']),
                        child: Text(
                          '${t['nom'] ?? ''} ${t['prenom'] ?? ''}'.trim(),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (v) => setLocal(() => ensId = v),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: m,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.filter_month'.tr(),
                        ),
                        items: List.generate(
                          12,
                          (i) => DropdownMenuItem(
                            value: i + 1,
                            child: Text('${i + 1}'),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) setLocal(() => m = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        value: y,
                        decoration: InputDecoration(
                          labelText: 'admin_ui.paiements.filter_year'.tr(),
                        ),
                        items: [
                          for (var yy = y - 2; yy <= y + 1; yy++)
                            DropdownMenuItem(value: yy, child: Text('$yy')),
                        ],
                        onChanged: (v) {
                          if (v != null) setLocal(() => y = v);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          FilledButton(
            onPressed: ensId == null
                ? null
                : () async {
                    Navigator.pop(ctx);
                    try {
                      await prov.generer(
                        enseignantId: ensId!,
                        mois: m,
                        annee: y,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'admin_ui.gestion_paie.generer_ok'.tr(),
                            ),
                          ),
                        );
                      }
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'admin_ui.gestion_paie.generer_err'.tr(),
                            ),
                          ),
                        );
                      }
                    }
                  },
            child: Text('admin_ui.form.create'.tr()),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmMasse(BuildContext context) async {
    final prov = context.read<PaieEnseignantV2Provider>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.gestion_paie.masse_title'.tr()),
        content: Text(
          'admin_ui.gestion_paie.masse_body'.tr(
            namedArgs: {
              'mois': '${prov.mois}',
              'annee': '${prov.annee}',
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AdminUiColors.success,
              foregroundColor: const Color(0xFFFFFFFF),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('admin_ui.gestion_paie.masse_confirm'.tr()),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      final data = await prov.genererMasse();
      final inner = data['data'];
      final created = inner is Map ? _toInt(inner['created']) : 0;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'admin_ui.gestion_paie.masse_ok'.tr(
                namedArgs: {'n': '$created'},
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PaieEnseignantV2Provider>();
    final slice = prov.pageSlice;
    final sum = prov.summary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageTitle(
          icon: Icons.account_balance_wallet_outlined,
          titleKey: 'admin_ui.gestion_paie.title',
          breadcrumbs: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.gestion_paie.breadcrumb'),
          ],
          actions: [
            FilledButton.icon(
              onPressed:
                  prov.loading ? null : () => _openGenererDialog(context),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.gestion_paie.btn_generer'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.primary,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
            FilledButton.icon(
              onPressed: prov.loading ? null : () => _confirmMasse(context),
              icon: const Icon(Icons.groups_outlined, size: 20),
              label: Text('admin_ui.gestion_paie.btn_masse'.tr()),
              style: FilledButton.styleFrom(
                backgroundColor: AdminUiColors.success,
                foregroundColor: const Color(0xFFFFFFFF),
              ),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SummaryRow(
                        totalPaies: '${_toInt(sum['total_paies'])}',
                        attente: '${_toInt(sum['total_attente'])}',
                        approuve: '${_toInt(sum['total_approuve'])}',
                        montant: _money(sum['montant_total_net']),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: prov.items.isEmpty && !prov.loading
                            ? AdminEmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: 'admin_ui.gestion_paie.empty_title'.tr(),
                                subtitle:
                                    'admin_ui.gestion_paie.empty_subtitle'.tr(),
                              )
                            : AdminDataTable(
                                filterBar: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'admin_ui.gestion_paie.list_title'.tr(),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AdminUiColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        SizedBox(
                                          width: 120,
                                          child: DropdownButtonFormField<int>(
                                            key: ValueKey(
                                              'pm_${prov.mois}_${prov.annee}',
                                            ),
                                            initialValue: prov.mois,
                                            decoration: InputDecoration(
                                              labelText:
                                                  'admin_ui.paiements.filter_month'
                                                      .tr(),
                                              isDense: true,
                                            ),
                                            items: List.generate(
                                              12,
                                              (i) => DropdownMenuItem(
                                                value: i + 1,
                                                child: Text('${i + 1}'),
                                              ),
                                            ),
                                            onChanged: (v) {
                                              if (v == null) return;
                                              prov.setMoisAnnee(v, prov.annee);
                                              prov.loadRapport();
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: 120,
                                          child: DropdownButtonFormField<int>(
                                            key: ValueKey(
                                              'py_${prov.mois}_${prov.annee}',
                                            ),
                                            initialValue: prov.annee,
                                            decoration: InputDecoration(
                                              labelText:
                                                  'admin_ui.paiements.filter_year'
                                                      .tr(),
                                              isDense: true,
                                            ),
                                            items: [
                                              for (var yy = prov.annee - 2;
                                                  yy <= prov.annee + 1;
                                                  yy++)
                                                DropdownMenuItem(
                                                  value: yy,
                                                  child: Text('$yy'),
                                                ),
                                            ],
                                            onChanged: (v) {
                                              if (v == null) return;
                                              prov.setMoisAnnee(prov.mois, v);
                                              prov.loadRapport();
                                            },
                                          ),
                                        ),
                                        SizedBox(
                                          width: 160,
                                          child:
                                              DropdownButtonFormField<String>(
                                            key: ValueKey(
                                              'pst_${prov.statutFilter}',
                                            ),
                                            initialValue:
                                                prov.statutFilter.isEmpty
                                                    ? ''
                                                    : prov.statutFilter,
                                            decoration: InputDecoration(
                                              labelText:
                                                  'admin_ui.paiements.filter_status'
                                                      .tr(),
                                              isDense: true,
                                            ),
                                            items: [
                                              DropdownMenuItem(
                                                value: '',
                                                child: Text(
                                                  'admin_ui.filters.all'.tr(),
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'attente',
                                                child: Text(
                                                  'admin_ui.status.attente'
                                                      .tr(),
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'approuve',
                                                child: Text(
                                                  'admin_ui.status.approuve'
                                                      .tr(),
                                                ),
                                              ),
                                              DropdownMenuItem(
                                                value: 'refuse',
                                                child: Text(
                                                  'admin_ui.status.refuse'.tr(),
                                                ),
                                              ),
                                            ],
                                            onChanged: (v) =>
                                                prov.setStatut(v ?? ''),
                                          ),
                                        ),
                                        OutlinedButton.icon(
                                          onPressed: prov.loading
                                              ? null
                                              : () => _exportCsv(prov),
                                          icon: const Icon(
                                            Icons.download_outlined,
                                            size: 18,
                                          ),
                                          label: Text(
                                            'admin_ui.gestion_paie.export'.tr(),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor:
                                                AdminUiColors.textPrimary,
                                            side: const BorderSide(
                                              color: AdminUiColors.border,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                searchHintKey: 'admin_ui.gestion_paie.search',
                                searchController: _search,
                                onSearchSubmitted: (_) {
                                  prov.setSearch(_search.text);
                                },
                                columns: [
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.gestion_paie.col_enseignant',
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['enseignant_nom'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.gestion_paie.col_periode',
                                    width: 100,
                                    cellBuilder: (_, row, __) => Text(
                                      '${row['mois'] ?? '-'}/${row['annee'] ?? '-'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.gestion_paie.col_heures',
                                    width: 88,
                                    cellBuilder: (_, row, __) => Text(
                                      _toDouble(row['heures'])
                                          .toStringAsFixed(1),
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.gestion_paie.col_brut',
                                    width: 100,
                                    cellBuilder: (_, row, __) =>
                                        Text(_money(row['salaire_brut'])),
                                  ),
                                  AdminDataColumn(
                                    labelKey:
                                        'admin_ui.gestion_paie.col_deductions',
                                    width: 100,
                                    cellBuilder: (_, row, __) =>
                                        Text(_money(row['deductions'])),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.gestion_paie.col_net',
                                    width: 100,
                                    cellBuilder: (_, row, __) =>
                                        Text(_money(row['salaire_net'])),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.table.col_status',
                                    width: 120,
                                    cellBuilder: (_, row, __) =>
                                        AdminStatusBadge(
                                      status: '${row['statut'] ?? 'attente'}',
                                    ),
                                  ),
                                  AdminDataColumn(
                                    labelKey: 'admin_ui.table.col_action',
                                    width: 140,
                                    cellBuilder: (_, row, __) {
                                      final id =
                                          (row['id'] as num?)?.toInt() ?? 0;
                                      final st =
                                          (row['statut'] ?? '').toString();
                                      return Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (st == 'attente') ...[
                                            IconButton(
                                              tooltip:
                                                  'admin_ui.gestion_paie.approve'
                                                      .tr(),
                                              icon: const Icon(
                                                Icons.check_circle_outline,
                                                size: 22,
                                                color: Color(0xFF22C55E),
                                              ),
                                              onPressed: () =>
                                                  prov.updatePaie(id, {
                                                'statut': 'approuve',
                                              }),
                                            ),
                                            IconButton(
                                              tooltip:
                                                  'admin_ui.gestion_paie.refuse'
                                                      .tr(),
                                              icon: const Icon(
                                                Icons.cancel_outlined,
                                                size: 22,
                                                color: Color(0xFFEF4444),
                                              ),
                                              onPressed: () =>
                                                  prov.updatePaie(id, {
                                                'statut': 'refuse',
                                              }),
                                            ),
                                          ],
                                        ],
                                      );
                                    },
                                  ),
                                ],
                                rows: slice,
                                totalCount: prov.total,
                                page: prov.currentPage,
                                pageSize: PaieEnseignantV2Provider.perPage,
                                onPageChanged: (p) => prov.setPage(p),
                              ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.totalPaies,
    required this.attente,
    required this.approuve,
    required this.montant,
  });

  final String totalPaies;
  final String attente;
  final String approuve;
  final String montant;

  @override
  Widget build(BuildContext context) {
    Widget card({
      required String labelKey,
      required String value,
      required IconData icon,
      required Color iconColor,
    }) {
      return Expanded(
        child: Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: AdminUiColors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labelKey.tr(),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AdminUiColors.sectionLabel,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        value,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AdminUiColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(icon, size: 28, color: iconColor),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        card(
          labelKey: 'admin_ui.gestion_paie.sum_total',
          value: totalPaies,
          icon: Icons.description_outlined,
          iconColor: AdminUiColors.primary,
        ),
        const SizedBox(width: 8),
        card(
          labelKey: 'admin_ui.gestion_paie.sum_pending',
          value: attente,
          icon: Icons.schedule_outlined,
          iconColor: const Color(0xFFF59E0B),
        ),
        const SizedBox(width: 8),
        card(
          labelKey: 'admin_ui.gestion_paie.sum_approved',
          value: approuve,
          icon: Icons.check_circle_outline,
          iconColor: const Color(0xFF22C55E),
        ),
        const SizedBox(width: 8),
        card(
          labelKey: 'admin_ui.gestion_paie.sum_amount',
          value: montant,
          icon: Icons.payments_outlined,
          iconColor: AdminUiColors.primary,
        ),
      ],
    );
  }
}
