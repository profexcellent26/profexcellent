import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/utils/export_file_handler.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/etudiants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/etudiants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class EtudiantsListScreen extends StatefulWidget {
  const EtudiantsListScreen({super.key});

  @override
  State<EtudiantsListScreen> createState() => _EtudiantsListScreenState();
}

class _EtudiantsListScreenState extends State<EtudiantsListScreen> {
  final _search = TextEditingController();
  final _repo = EtudiantsV2Repository();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load(page: 1);
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({required int page}) {
    return context.read<EtudiantsV2Provider>().load(
      query: {
        'page': page,
        'per_page': EtudiantsV2Provider.perPage,
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      },
    );
  }

  String _typeCoursLabel(String? raw) {
    final k = (raw ?? 'presentiel').trim();
    return 'admin_ui.etudiant_form.type_$k'.tr();
  }

  String _statusRaw(Map<String, dynamic> row) {
    return '${row['status'] ?? row['statut'] ?? row['paiement_statut'] ?? 'actif'}';
  }

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('admin_ui.form.delete'.tr()),
            content: Text('admin_ui.etudiants.delete_confirm'.tr()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text('app.cancel'.tr()),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('app.confirm'.tr()),
              ),
            ],
          ),
        ) ??
        false;
    if (!ok || !mounted) return;
    try {
      await _repo.delete(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.etudiants.deleted_ok'.tr())),
        );
        await _load(page: context.read<EtudiantsV2Provider>().currentPage);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.generic'.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<EtudiantsV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.etudiants',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.students'),
          ],
          onRefresh: () => _load(page: prov.currentPage),
          actions: [
            IconButton(
              tooltip: 'export.pdf'.tr(),
              onPressed: () async {
                try {
                  final file = await context.read<ExportV2Provider>().run(
                        () => context
                            .read<ExportV2Provider>()
                            .repo
                            .getEtudiantsPdf(),
                      );
                  await ExportFileHandler.saveOrShare(file);
                } catch (_) {}
              },
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
            IconButton(
              tooltip: 'export.excel'.tr(),
              onPressed: () async {
                try {
                  final file = await context.read<ExportV2Provider>().run(
                        () => context
                            .read<ExportV2Provider>()
                            .repo
                            .getEtudiantsExcel(),
                      );
                  await ExportFileHandler.saveOrShare(file);
                } catch (_) {}
              },
              icon: const Icon(Icons.table_chart_outlined),
            ),
            const SizedBox(width: 8),
            OutlinedButton.icon(
              onPressed: () => context.go('/admin/etudiants/partis'),
              icon: const Icon(Icons.person_off_outlined, size: 18),
              label: Text('admin_ui.etudiants.left_link'.tr()),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => context.go('/admin/etudiants/new'),
              icon: const Icon(Icons.person_add, size: 20),
              label: Text('admin_ui.etudiants.new'.tr()),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : AdminDataTable(
                    searchHintKey: 'admin_ui.etudiants.search',
                    searchController: _search,
                    onSearchSubmitted: (_) => _load(page: 1),
                    onRowTap: (i, row) =>
                        context.go('/admin/etudiants/${row['id']}'),
                    columns: [
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_index',
                        width: 48,
                        cellBuilder: (_, __, i) => Text(
                          '${(prov.currentPage - 1) * EtudiantsV2Provider.perPage + i + 1}',
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_numero',
                        width: 120,
                        cellBuilder: (_, row, __) =>
                            Text('${row['numero_etudiant'] ?? '-'}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_name',
                        cellBuilder: (_, row, __) => Text(
                          '${row['nom'] ?? ''} ${row['prenom'] ?? ''}'.trim(),
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_parent',
                        width: 160,
                        cellBuilder: (_, row, __) => Text(
                          '${row['nom_parent'] ?? row['nom_prenom_parent'] ?? row['email'] ?? '-'}',
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_level',
                        width: 100,
                        cellBuilder: (_, row, __) =>
                            Text('${row['niveau_scolaire'] ?? '-'}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_group',
                        width: 100,
                        cellBuilder: (_, row, __) =>
                            Text('${row['groupe_nom'] ?? '-'}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_type_cours',
                        width: 130,
                        cellBuilder: (_, row, __) => Text(
                          _typeCoursLabel(
                              '${row['type_cours'] ?? 'presentiel'}'),
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.etudiants.col_enrolled',
                        width: 110,
                        cellBuilder: (_, row, __) =>
                            Text('${row['date_inscription'] ?? '-'}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_status',
                        width: 120,
                        cellBuilder: (_, row, __) =>
                            AdminStatusBadge(status: _statusRaw(row)),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_action',
                        width: 120,
                        cellBuilder: (_, row, __) {
                          final id = '${row['id']}';
                          return AdminTableIconActions(
                            onView: () => context.go('/admin/etudiants/$id'),
                            onEdit: () =>
                                context.go('/admin/etudiants/$id/edit'),
                            onDelete: () => _confirmDelete(id),
                          );
                        },
                      ),
                    ],
                    rows: prov.items,
                    totalCount: prov.total,
                    page: prov.currentPage,
                    pageSize: EtudiantsV2Provider.perPage,
                    onPageChanged: (p) => _load(page: p),
                  ),
          ),
        ),
      ],
    );
  }
}
