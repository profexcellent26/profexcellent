import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/formation_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class FormationsListScreen extends StatefulWidget {
  const FormationsListScreen({super.key});

  @override
  State<FormationsListScreen> createState() => _FormationsListScreenState();
}

class _FormationsListScreenState extends State<FormationsListScreen> {
  final _repo = FormationV2Repository();
  String _statut = '';
  bool _showArchived = false;
  final _search = TextEditingController();
  int _page = 1;
  static const _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final q = <String, dynamic>{};
    if (_statut.isNotEmpty) q['statut'] = _statut;
    await context.read<FormationV2Provider>().load(query: q);
  }

  List<Map<String, dynamic>> _visible(List<Map<String, dynamic>> all) {
    var rows = all;
    if (_showArchived) {
      rows = rows.where((f) => '${f['statut']}' == 'archive').toList();
    } else {
      rows = rows.where((f) => '${f['statut']}' != 'archive').toList();
    }
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return rows;
    return rows
        .where((f) => '${f['titre']}'.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<FormationV2Provider>();
    final visible = _visible(prov.items);
    final total = visible.length;
    final from = (_page - 1) * _pageSize;
    final slice = visible.skip(from).take(_pageSize).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.formations',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.formations'),
          ],
          onRefresh: _reload,
          actions: [
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () => setState(() {
                _showArchived = !_showArchived;
                _page = 1;
              }),
              child: Text('admin_ui.formations.restore'.tr()),
            ),
            const SizedBox(width: 8),
            FilledButton.icon(
              onPressed: () => context.go('/admin/formations/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.formations.new'.tr()),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: '', label: Text('admin_v2.formations.all'.tr())),
              ButtonSegment(
                  value: 'brouillon',
                  label: Text('admin_v2.formations.brouillon'.tr())),
              ButtonSegment(
                  value: 'publie',
                  label: Text('admin_v2.formations.publie'.tr())),
              ButtonSegment(
                  value: 'archive',
                  label: Text('admin_v2.formations.archive'.tr())),
            ],
            selected: {_statut},
            onSelectionChanged: (v) {
              setState(() => _statut = v.first);
              _reload();
            },
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.items.isEmpty
                    ? Center(
                        child: Text('admin_v2.formations.empty_title'.tr()))
                    : AdminDataTable(
                        searchHintKey: 'admin_ui.formations.search',
                        searchController: _search,
                        onSearchSubmitted: (_) => setState(() => _page = 1),
                        columns: [
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_index',
                            width: 48,
                            cellBuilder: (_, __, i) => Text('${from + i + 1}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_id',
                            width: 110,
                            cellBuilder: (_, row, __) =>
                                Text('PE-F-${row['id']}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.formations.col_free_paid',
                            width: 120,
                            cellBuilder: (_, row, __) {
                              final prix =
                                  (row['prix'] as num?)?.toDouble() ?? 0;
                              final free = prix <= 0;
                              return Row(
                                children: [
                                  Icon(
                                    free
                                        ? Icons.check_box_outline_blank
                                        : Icons.paid_outlined,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(free
                                      ? 'admin_ui.formations.free'.tr()
                                      : 'admin_ui.formations.paid'.tr()),
                                ],
                              );
                            },
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.formations.col_course',
                            cellBuilder: (_, row, __) =>
                                Text('${row['titre']}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.formations.col_price',
                            width: 80,
                            cellBuilder: (_, row, __) =>
                                Text('${row['prix'] ?? 0}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.formations.col_teacher',
                            width: 140,
                            cellBuilder: (_, row, __) =>
                                Text('${row['enseignant_nom'] ?? '-'}'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_status',
                            width: 120,
                            cellBuilder: (_, row, __) => AdminStatusBadge(
                                status: '${row['statut']}' == 'publie'
                                    ? 'actif'
                                    : '${row['statut']}' == 'archive'
                                        ? 'inactif'
                                        : 'attente'),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_action',
                            width: 140,
                            cellBuilder: (_, row, __) {
                              final id = '${row['id']}';
                              final archived = '${row['statut']}' == 'archive';
                              Future<void> pushPayload(String statut) async {
                                final payload = <String, dynamic>{
                                  'titre': row['titre'],
                                  'description': row['description'] ?? ' ',
                                  'type': row['type'],
                                  'enseignant_id': row['enseignant_id'],
                                  'matiere_id': row['matiere_id'],
                                  'niveau_id': row['niveau_id'],
                                  'prix': row['prix'],
                                  'duree_heures': row['duree_heures'],
                                  'lien_live': row['lien_live'] ?? '',
                                  'video_url': row['video_url'] ?? '',
                                  'thumbnail_url': row['thumbnail_url'] ?? '',
                                  'statut': statut,
                                };
                                if (row['categorie_id'] != null) {
                                  payload['categorie_id'] = row['categorie_id'];
                                }
                                await _repo.update(id, payload);
                                await _reload();
                              }

                              if (archived) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'admin_ui.formations.restore_one'
                                          .tr(),
                                      onPressed: () => pushPayload('brouillon'),
                                      icon: const Icon(Icons.restore_page,
                                          color: Color(0xFFF59E0B)),
                                    ),
                                  ],
                                );
                              }
                              return AdminTableIconActions(
                                onView: () =>
                                    context.go('/admin/formations/$id'),
                                onEdit: () =>
                                    context.go('/admin/formations/$id'),
                                onDelete: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(
                                          'admin_ui.formations.delete_title'
                                              .tr()),
                                      content: Text(
                                          'admin_ui.formations.delete_msg'
                                              .tr()),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child:
                                              Text('admin_ui.form.cancel'.tr()),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: Text(
                                              'admin_ui.actions.delete'.tr()),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true && context.mounted) {
                                    await pushPayload('archive');
                                  }
                                },
                              );
                            },
                          ),
                        ],
                        rows: slice,
                        totalCount: total,
                        page: _page,
                        pageSize: _pageSize,
                        onPageChanged: (p) => setState(() => _page = p),
                      ),
          ),
        ),
      ],
    );
  }
}
