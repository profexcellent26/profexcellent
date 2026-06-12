import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/categories_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _search = TextEditingController();
  int _page = 1;
  static const _pageSize = 10;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<CategoriesV2Provider>().load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> all) {
    final q = _search.text.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((e) {
      final t =
          '${e['titre_fr']} ${e['titre_en']} ${e['titre_ar']} ${e['public_code']}'
              .toLowerCase();
      return t.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<CategoriesV2Provider>();
    final filtered = _filtered(prov.items);
    final total = filtered.length;
    final from = (_page - 1) * _pageSize;
    final slice = filtered.skip(from).take(_pageSize).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.categories',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.courses'),
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.categories'),
          ],
          onRefresh: () => prov.load(),
          actions: [
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => context.go('/admin/formations/categories/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.categories.new'.tr()),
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
                    searchHintKey: 'admin_ui.categories.search',
                    searchController: _search,
                    onSearchSubmitted: (_) => setState(() => _page = 1),
                    columns: [
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_index',
                        width: 56,
                        cellBuilder: (_, __, i) => Text('${from + i + 1}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_id',
                        width: 120,
                        cellBuilder: (_, row, __) =>
                            Text('${row['public_code'] ?? ''}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.categories.title',
                        cellBuilder: (_, row, __) => Row(
                          children: [
                            if ((row['icon_url'] ?? '').toString().isNotEmpty)
                              Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.network(
                                    '${row['icon_url']}',
                                    width: 32,
                                    height: 32,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(
                                        Icons.folder_outlined,
                                        size: 28),
                                  ),
                                ),
                              ),
                            Expanded(
                              child: Text(
                                '${row['titre_fr'] ?? row['titre_en'] ?? row['titre_ar'] ?? '-'}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.categories.featured',
                        width: 110,
                        cellBuilder: (_, row, __) {
                          final f =
                              (row['featured'] == 1 || row['featured'] == true);
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: f
                                  ? const Color(0xFF22C55E)
                                  : const Color(0xFFE5E7EB),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              f
                                  ? 'admin_ui.categories.yes'.tr()
                                  : 'admin_ui.categories.no'.tr(),
                              style: TextStyle(
                                color: f
                                    ? const Color(0xFFFFFFFF)
                                    : const Color(0xDD000000),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.categories.color',
                        width: 140,
                        cellBuilder: (_, row, __) {
                          final hex = '${row['couleur'] ?? '#4F46E5'}';
                          Color c;
                          try {
                            final h = hex.replaceFirst('#', '');
                            c = Color(int.parse('FF$h', radix: 16));
                          } catch (_) {
                            c = AdminUiColors.primary;
                          }
                          return Row(
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: c,
                                  borderRadius: BorderRadius.circular(6),
                                  border:
                                      Border.all(color: AdminUiColors.border),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(hex.toUpperCase(),
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600)),
                            ],
                          );
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_status',
                        width: 120,
                        cellBuilder: (_, row, __) {
                          final a = row['actif'] == 1 || row['actif'] == true;
                          return AdminStatusBadge(
                              status: a ? 'actif' : 'inactif');
                        },
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.table.col_action',
                        width: 200,
                        cellBuilder: (_, row, i) {
                          final id = '${row['id']}';
                          return AdminTableIconActions(
                            showReorder: true,
                            onEdit: () => context
                                .go('/admin/formations/categories/$id/edit'),
                            onDelete: () async {
                              final ok = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: Text(
                                      'admin_ui.categories.delete_title'.tr()),
                                  content: Text(
                                      'admin_ui.categories.delete_message'
                                          .tr()),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: Text('admin_ui.form.cancel'.tr()),
                                    ),
                                    FilledButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child:
                                          Text('admin_ui.actions.delete'.tr()),
                                    ),
                                  ],
                                ),
                              );
                              if (ok == true && context.mounted) {
                                await prov.destroy(id);
                              }
                            },
                            onMoveUp:
                                from + i > 0 ? () => prov.moveUp(id) : null,
                            onMoveDown: from + i < filtered.length - 1
                                ? () => prov.moveDown(id)
                                : null,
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
