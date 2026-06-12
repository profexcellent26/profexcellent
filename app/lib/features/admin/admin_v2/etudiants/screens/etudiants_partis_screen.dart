import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/utils/export_file_handler.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class EtudiantsPartisScreen extends StatefulWidget {
  const EtudiantsPartisScreen({super.key});

  @override
  State<EtudiantsPartisScreen> createState() => _EtudiantsPartisScreenState();
}

class _EtudiantsPartisScreenState extends State<EtudiantsPartisScreen> {
  final _repo = EtudiantsV2Repository();
  final _search = TextEditingController();
  bool _loading = true;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await _repo.partis(
      search: _search.text.trim().isEmpty ? null : _search.text.trim(),
    );
    final raw = ((res['data'] as Map?)?['items']) as List?;
    _items = raw == null
        ? []
        : raw.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _reactivate(Map<String, dynamic> row) async {
    final nom = '${row['nom'] ?? ''}'.trim();
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('admin_ui.partis.reactivate_title'.tr()),
            content: Text(
              'admin_ui.partis.reactivate_msg'.tr(namedArgs: {'name': nom}),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('app.cancel'.tr()),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('admin_ui.partis.reactivate_ok'.tr()),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    await _repo.reactiver('${row['id']}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('admin_ui.partis.reactivated_ok'.tr())),
      );
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.partis.title',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.partis.breadcrumb'),
          ],
          onRefresh: _load,
          actions: [
            IconButton(
              tooltip: 'export.pdf'.tr(),
              onPressed: () async {
                final file = await context.read<ExportV2Provider>().run(
                      () =>
                          context.read<ExportV2Provider>().repo.getEtudiantsPdf(
                        query: {'statut': 'parti'},
                      ),
                    );
                await ExportFileHandler.saveOrShare(file);
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
            TextButton.icon(
              onPressed: () => context.go('/admin/etudiants'),
              icon: const Icon(Icons.arrow_back, size: 18),
              label: Text('admin_ui.partis.back_active'.tr()),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: _loading
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem,
                  )
                : _items.isEmpty
                    ? AdminEmptyState(
                        icon: Icons.person_off_outlined,
                        title: 'admin_ui.partis.title'.tr(),
                        subtitle: 'app.empty.subtitle'.tr(),
                      )
                    : AdminDataTable(
                        searchHintKey: 'admin_v2.etudiants.search',
                        searchController: _search,
                        onSearchSubmitted: (_) => _load(),
                        columns: [
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_index',
                            width: 48,
                            cellBuilder: (_, __, i) => Text('${i + 1}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.etudiants.col_numero',
                            cellBuilder: (_, row, __) => Text(
                              '${row['numero_etudiant'] ?? '-'}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.etudiants.col_name',
                            cellBuilder: (_, row, __) => Text(
                              '${row['nom'] ?? ''} ${row['prenom'] ?? ''}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.etudiants.col_level',
                            cellBuilder: (_, row, __) => Text(
                              '${row['niveau_scolaire'] ?? '-'}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.partis.col_depart',
                            cellBuilder: (_, row, __) => Text(
                              '${row['date_depart'] ?? '-'}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.partis.col_motif',
                            cellBuilder: (_, row, __) => Text(
                              '${row['motif_depart'] ?? '-'}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.partis.col_solde',
                            cellBuilder: (_, row, __) {
                              final solde =
                                  (row['solde_final'] as num?)?.toDouble() ?? 0;
                              return Text(
                                '${solde.toStringAsFixed(2)} MAD',
                                style: TextStyle(
                                  color: solde <= 0
                                      ? AdminUiColors.primary
                                      : const Color(0xFFEF4444),
                                  fontWeight: FontWeight.w600,
                                ),
                              );
                            },
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_action',
                            width: 120,
                            cellBuilder: (_, row, __) => Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Tooltip(
                                  message: 'admin_ui.actions.view'.tr(),
                                  child: InkWell(
                                    onTap: () => context.go(
                                      '/admin/etudiants/${row['id']}',
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.visibility_outlined,
                                        size: 20,
                                        color: const Color(0xFF2563EB),
                                      ),
                                    ),
                                  ),
                                ),
                                Tooltip(
                                  message: 'admin_ui.partis.reactivate_ok'.tr(),
                                  child: InkWell(
                                    onTap: () => _reactivate(row),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(6),
                                      child: Icon(
                                        Icons.restart_alt_rounded,
                                        size: 20,
                                        color: const Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        rows: _items,
                      ),
          ),
        ),
      ],
    );
  }
}
