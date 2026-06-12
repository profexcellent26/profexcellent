import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/groupes_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class GroupesListScreen extends StatefulWidget {
  const GroupesListScreen({super.key});

  @override
  State<GroupesListScreen> createState() => _GroupesListScreenState();
}

class _GroupesListScreenState extends State<GroupesListScreen> {
  final _search = TextEditingController();
  final _repo = GroupesV2Repository();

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
    return context.read<GroupesV2Provider>().load(
      query: {
        'page': page,
        'per_page': GroupesV2Provider.perPage,
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      },
    );
  }

  String _peId(dynamic id) {
    final n = int.tryParse('$id') ?? 0;
    return 'PE-${n.toString().padLeft(6, '0')}';
  }

  String _typeCoursLabel(String? raw) {
    final k = (raw ?? 'presentiel').trim();
    return 'admin_ui.etudiant_form.type_$k'.tr();
  }

  Future<void> _openPreview(String id) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.groupes.preview_title'.tr()),
        content: FutureBuilder<Map<String, dynamic>>(
          future: _repo.detail(id),
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) {
              return const SizedBox(
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snap.hasError || snap.data == null) {
              return Text('app.error.generic'.tr());
            }
            final inner = snap.data!['data'];
            final g = inner is Map ? inner['groupe'] as Map? : null;
            if (g == null) return Text('app.error.generic'.tr());
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _previewRow('admin_ui.groupes.col_nom', '${g['nom'] ?? '—'}'),
                  _previewRow(
                    'admin_ui.groupes.col_niveau',
                    '${g['niveau_nom'] ?? '—'}',
                  ),
                  _previewRow(
                    'admin_ui.groupes.col_enseignant',
                    '${g['enseignant_nom'] ?? '—'}',
                  ),
                  _previewRow(
                    'admin_ui.groupes.col_type',
                    _typeCoursLabel('${g['type_cours'] ?? ''}'),
                  ),
                  _previewRow(
                    'admin_ui.groupes.col_capacite',
                    '${g['capacite'] ?? '—'}',
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('app.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.go('/admin/groupes/$id/edit');
            },
            child: Text('admin_ui.actions.edit'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _previewRow(String labelKey, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              labelKey.tr(),
              style: const TextStyle(
                color: AdminUiColors.sectionLabel,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('admin_ui.form.delete'.tr()),
            content: Text('admin_ui.groupes.delete_confirm'.tr()),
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
          SnackBar(content: Text('admin_ui.groupes.deleted_ok'.tr())),
        );
        await _load(page: context.read<GroupesV2Provider>().currentPage);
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
    final prov = context.watch<GroupesV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.groupes',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.nav.section_centre'),
            AdminBreadcrumbItem(labelKey: 'admin_ui.shell.groupes'),
          ],
          onRefresh: () => _load(page: prov.currentPage),
          actions: [
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => context.go('/admin/groupes/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.shell.groupe_new'.tr()),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.items.isEmpty
                    ? AdminEmptyState(
                        icon: Icons.groups_outlined,
                        title: 'admin_v2.groupes.empty_title'.tr(),
                        subtitle: 'admin_v2.groupes.empty_subtitle'.tr(),
                      )
                    : AdminDataTable(
                        searchHintKey: 'admin_ui.groupes.search',
                        searchController: _search,
                        onSearchSubmitted: (_) => _load(page: 1),
                        onRowTap: (_, row) => _openPreview('${row['id']}'),
                        columns: [
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_index',
                            width: 48,
                            cellBuilder: (_, __, i) => Text(
                              '${(prov.currentPage - 1) * GroupesV2Provider.perPage + i + 1}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_id',
                            width: 112,
                            cellBuilder: (_, row, __) => Text(_peId(row['id'])),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_nom',
                            cellBuilder: (_, row, __) => Text(
                              '${row['nom'] ?? '—'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_niveau',
                            width: 140,
                            cellBuilder: (_, row, __) =>
                                Text('${row['niveau_nom'] ?? '—'}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_enseignant',
                            width: 160,
                            cellBuilder: (_, row, __) => Text(
                              '${row['enseignant_nom'] ?? '—'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_type',
                            width: 130,
                            cellBuilder: (_, row, __) => Text(
                              _typeCoursLabel('${row['type_cours'] ?? ''}'),
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_capacite',
                            width: 90,
                            cellBuilder: (_, row, __) =>
                                Text('${row['capacite'] ?? '—'}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.groupes.col_students',
                            width: 100,
                            cellBuilder: (_, row, __) =>
                                Text('${row['etudiants_count'] ?? 0}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_action',
                            width: 120,
                            cellBuilder: (_, row, __) {
                              final id = '${row['id']}';
                              return AdminTableIconActions(
                                onView: () => _openPreview(id),
                                onEdit: () =>
                                    context.go('/admin/groupes/$id/edit'),
                                onDelete: () => _confirmDelete(id),
                              );
                            },
                          ),
                        ],
                        rows: prov.items,
                        totalCount: prov.total,
                        page: prov.currentPage,
                        pageSize: GroupesV2Provider.perPage,
                        onPageChanged: (p) => _load(page: p),
                      ),
          ),
        ),
      ],
    );
  }
}
