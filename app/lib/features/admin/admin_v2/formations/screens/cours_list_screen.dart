import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/formation_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/formation_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/cours_statut_badge.dart';

class CoursListScreen extends StatefulWidget {
  const CoursListScreen({super.key});

  @override
  State<CoursListScreen> createState() => _CoursListScreenState();
}

class _CoursListScreenState extends State<CoursListScreen> {
  final _repo = FormationV2Repository();
  final _search = TextEditingController();
  int? _mois;
  String _statutFilter = '';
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
    await context.read<FormationV2Provider>().load();
  }

  String _normStatut(Map<String, dynamic> row) {
    return CoursStatutBadge.normalizeKey('${row['statut']}');
  }

  DateTime? _parseDate(dynamic v) {
    if (v == null) return null;
    final s = '$v'.trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s.split(' ').first);
  }

  List<Map<String, dynamic>> _visible(List<Map<String, dynamic>> all) {
    var rows = all;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      rows = rows.where((f) {
        final titre = '${f['titre']}'.toLowerCase();
        final ens = '${f['enseignant_nom'] ?? ''}'.toLowerCase();
        return titre.contains(q) || ens.contains(q);
      }).toList();
    }
    if (_statutFilter.isNotEmpty) {
      rows = rows.where((f) => _normStatut(f) == _statutFilter).toList();
    }
    if (_mois != null) {
      rows = rows.where((f) {
        final d = _parseDate(f['date_debut']);
        return d != null && d.month == _mois;
      }).toList();
    }
    return rows;
  }

  String _fmtDate(dynamic v) {
    final d = _parseDate(v);
    if (d == null) return '—';
    return DateFormat.yMd().format(d);
  }

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('admin_ui.cours.delete_title'.tr()),
        content: Text('admin_ui.cours.delete_msg'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('admin_ui.form.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('admin_ui.actions.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await _repo.delete(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('admin_ui.cours.deleted_ok'.tr())),
        );
        await _reload();
        setState(() => _page = 1);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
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
          titleKey: 'admin_ui.shell.cours',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.courses',
              path: '/admin/cours',
            ),
          ],
          onRefresh: _reload,
          actions: [
            FilledButton.icon(
              onPressed: () => context.go('/admin/cours/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.cours.add_formation'.tr()),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: const BorderSide(color: AdminUiColors.border),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: LayoutBuilder(
                          builder: (context, c) {
                            final narrow = c.maxWidth < 720;
                            final filters = <Widget>[
                              SizedBox(
                                width: narrow ? double.infinity : 200,
                                child: DropdownButtonFormField<int?>(
                                  key: ValueKey<String>(
                                      'mois_${_mois ?? 'all'}'),
                                  decoration: InputDecoration(
                                    labelText:
                                        'admin_ui.cours.filter_month'.tr(),
                                    isDense: true,
                                  ),
                                  initialValue: _mois,
                                  items: [
                                    DropdownMenuItem<int?>(
                                      value: null,
                                      child: Text('admin_ui.filters.all'.tr()),
                                    ),
                                    for (var m = 1; m <= 12; m++)
                                      DropdownMenuItem<int?>(
                                        value: m,
                                        child: Text(
                                          DateFormat.MMMM().format(
                                            DateTime(2026, m),
                                          ),
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) => setState(() {
                                    _mois = v;
                                    _page = 1;
                                  }),
                                ),
                              ),
                              SizedBox(
                                width: narrow ? double.infinity : 200,
                                child: DropdownButtonFormField<String>(
                                  key: ValueKey<String>('sf_$_statutFilter'),
                                  decoration: InputDecoration(
                                    labelText: 'admin_ui.table.col_status'.tr(),
                                    isDense: true,
                                  ),
                                  initialValue: _statutFilter.isEmpty
                                      ? ''
                                      : _statutFilter,
                                  items: [
                                    DropdownMenuItem(
                                      value: '',
                                      child: Text('admin_ui.filters.all'.tr()),
                                    ),
                                    DropdownMenuItem(
                                      value: 'ouverte',
                                      child: Text(
                                        'admin_ui.cours.status_ouverte'.tr(),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'terminee',
                                      child: Text(
                                        'admin_ui.cours.status_terminee'.tr(),
                                      ),
                                    ),
                                    DropdownMenuItem(
                                      value: 'annulee',
                                      child: Text(
                                        'admin_ui.cours.status_annulee'.tr(),
                                      ),
                                    ),
                                  ],
                                  onChanged: (v) => setState(() {
                                    _statutFilter = v ?? '';
                                    _page = 1;
                                  }),
                                ),
                              ),
                            ];
                            final searchField = TextField(
                              controller: _search,
                              decoration: InputDecoration(
                                hintText: 'admin_ui.cours.search_hint'.tr(),
                                isDense: true,
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: AdminUiColors.textSecondary,
                                ),
                                filled: true,
                                fillColor: AdminUiColors.surfaceMuted,
                                border: OutlineInputBorder(
                                  borderRadius:
                                      BorderRadius.circular(AdminUiRadius.md),
                                ),
                              ),
                              onChanged: (_) => setState(() => _page = 1),
                            );
                            if (narrow) {
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final w in filters)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 10,
                                      ),
                                      child: w,
                                    ),
                                  searchField,
                                ],
                              );
                            }
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                filters[0],
                                const SizedBox(width: 12),
                                filters[1],
                                const Spacer(),
                                SizedBox(
                                  width: 280,
                                  child: searchField,
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: prov.loading && prov.items.isEmpty
                          ? const ProfSkeletonLoader(
                              variant: ProfSkeletonVariant.listItem,
                            )
                          : prov.items.isEmpty
                              ? Center(
                                  child: Text('admin_ui.cours.empty'.tr()),
                                )
                              : AdminDataTable(
                                  columns: [
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.table.col_index',
                                      width: 44,
                                      cellBuilder: (_, __, i) =>
                                          Text('${from + i + 1}'),
                                    ),
                                    AdminDataColumn(
                                      labelKey:
                                          'admin_ui.cours.col_nom_formation',
                                      cellBuilder: (_, row, __) =>
                                          Text('${row['titre']}'),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.cours.col_enseignant',
                                      width: 160,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['enseignant_nom'] ?? '—'}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.cours.col_date_debut',
                                      width: 110,
                                      cellBuilder: (_, row, __) =>
                                          Text(_fmtDate(row['date_debut'])),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.cours.col_date_fin',
                                      width: 110,
                                      cellBuilder: (_, row, __) =>
                                          Text(_fmtDate(row['date_fin'])),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.cours.col_places',
                                      width: 96,
                                      cellBuilder: (_, row, __) => Text(
                                        '${row['max_etudiants'] ?? '—'}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.cours.col_prix',
                                      width: 88,
                                      cellBuilder: (_, row, __) {
                                        final p =
                                            (row['prix'] as num?)?.toDouble() ??
                                                0;
                                        return Text(
                                          '${NumberFormat('#,##0.##').format(p)} DH',
                                        );
                                      },
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.table.col_status',
                                      width: 120,
                                      cellBuilder: (_, row, __) =>
                                          CoursStatutBadge(
                                        statut: '${row['statut']}',
                                      ),
                                    ),
                                    AdminDataColumn(
                                      labelKey: 'admin_ui.table.col_action',
                                      width: 100,
                                      cellBuilder: (_, row, __) {
                                        final id = '${row['id']}';
                                        return AdminTableIconActions(
                                          onEdit: () => context.go(
                                            '/admin/cours/$id',
                                          ),
                                          onDelete: () => _confirmDelete(id),
                                        );
                                      },
                                    ),
                                  ],
                                  rows: slice,
                                  totalCount: total,
                                  page: _page,
                                  pageSize: _pageSize,
                                  onPageChanged: (p) =>
                                      setState(() => _page = p),
                                ),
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
