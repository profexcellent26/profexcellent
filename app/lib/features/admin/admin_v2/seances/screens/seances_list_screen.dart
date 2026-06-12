import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/seances_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/seances_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/locator.dart';

class SeancesListScreen extends StatefulWidget {
  const SeancesListScreen({super.key});

  @override
  State<SeancesListScreen> createState() => _SeancesListScreenState();
}

class _SeancesListScreenState extends State<SeancesListScreen> {
  final _search = TextEditingController();
  final _repo = locator<SeancesV2Repository>();
  int _page = 1;
  static const _pageSize = 10;
  String? _filtreGroupe;
  String? _filtreEns;
  String? _filtreType;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SeancesV2Provider>().load();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filtered(List<Map<String, dynamic>> all) {
    var list = all;
    final q = _search.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((e) {
        final t =
            '${e['groupe_nom']} ${e['matiere_nom']} ${e['date']} ${e['enseignant_id']}'
                .toLowerCase();
        return t.contains(q);
      }).toList();
    }
    if (_filtreGroupe != null && _filtreGroupe!.isNotEmpty) {
      list = list.where((e) => '${e['groupe_nom']}' == _filtreGroupe).toList();
    }
    if (_filtreEns != null && _filtreEns!.isNotEmpty) {
      list = list.where((e) => '${e['enseignant_id']}' == _filtreEns).toList();
    }
    if (_filtreType != null && _filtreType!.isNotEmpty) {
      list = list.where((e) => '${e['type']}' == _filtreType).toList();
    }
    return list;
  }

  Future<void> _patchRow(
      Map<String, dynamic> row, Map<String, dynamic> patch) async {
    final id = row['id'];
    if (id == null) return;
    final merged = {...row, ...patch};
    final payload = <String, dynamic>{
      'groupe_id': (merged['groupe_id'] as num?)?.toInt() ?? 0,
      'enseignant_id': (merged['enseignant_id'] as num?)?.toInt() ?? 0,
      'matiere_id': (merged['matiere_id'] as num?)?.toInt() ?? 0,
      'date': '${merged['date']}',
      'heure_debut': '${merged['heure_debut']}',
      'heure_fin': '${merged['heure_fin']}',
      'type': '${merged['type'] ?? 'groupe'}',
      'lieu_ou_lien': '${merged['lieu_ou_lien'] ?? ''}',
      'statut': '${merged['statut'] ?? 'programmee'}',
      'satisfait': merged['satisfait'] == true ||
          merged['satisfait'] == 1 ||
          merged['satisfait'] == '1',
      'payee': merged['payee'] == true ||
          merged['payee'] == 1 ||
          merged['payee'] == '1',
      'validee': merged['validee'] == true ||
          merged['validee'] == 1 ||
          merged['validee'] == '1',
    };
    try {
      await _repo.update('$id', payload);
      if (mounted) await context.read<SeancesV2Provider>().load();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SeancesV2Provider>();
    final filtered = _filtered(prov.items);
    final total = filtered.length;
    final from = (_page - 1) * _pageSize;
    final slice = filtered.skip(from).take(_pageSize).toList();
    final groupes = prov.items
        .map((e) => '${e['groupe_nom'] ?? ''}')
        .toSet()
        .where((e) => e.isNotEmpty)
        .toList()
      ..sort();
    final ens = prov.items
        .map((e) => '${e['enseignant_id'] ?? ''}')
        .toSet()
        .where((e) => e.isNotEmpty)
        .toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.seances.title',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.breadcrumb.seances'),
          ],
          onRefresh: () => prov.load(),
          actions: [
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => context.go('/admin/seances/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.seances.new'.tr()),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: prov.loading && prov.items.isEmpty
                ? const ProfSkeletonLoader(
                    variant: ProfSkeletonVariant.listItem)
                : prov.error != null
                    ? AdminErrorState(
                        title: 'app.error.generic'.tr(),
                        onRetry: () => prov.load(),
                      )
                    : prov.items.isEmpty
                        ? AdminEmptyState(
                            icon: Icons.calendar_month_outlined,
                            title: 'admin_v2.seances.empty_title'.tr(),
                            subtitle: 'admin_v2.seances.empty_subtitle'.tr(),
                          )
                        : AdminDataTable(
                            filterBar: Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                SizedBox(
                                  width: 160,
                                  child: DropdownButtonFormField<String?>(
                                    key: ValueKey('fg_$_filtreGroupe'),
                                    initialValue: _filtreGroupe,
                                    decoration: InputDecoration(
                                      labelText:
                                          'admin_ui.seances.filter_group'.tr(),
                                      isDense: true,
                                    ),
                                    items: [
                                      DropdownMenuItem<String?>(
                                        value: null,
                                        child:
                                            Text('admin_ui.filters.all'.tr()),
                                      ),
                                      ...groupes.map(
                                        (g) => DropdownMenuItem<String?>(
                                          value: g,
                                          child: Text(g),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) => setState(() {
                                      _filtreGroupe = v;
                                      _page = 1;
                                    }),
                                  ),
                                ),
                                SizedBox(
                                  width: 140,
                                  child: DropdownButtonFormField<String?>(
                                    key: ValueKey('fe_$_filtreEns'),
                                    initialValue: _filtreEns,
                                    decoration: InputDecoration(
                                      labelText:
                                          'admin_ui.seances.filter_teacher'
                                              .tr(),
                                      isDense: true,
                                    ),
                                    items: [
                                      DropdownMenuItem<String?>(
                                        value: null,
                                        child:
                                            Text('admin_ui.filters.all'.tr()),
                                      ),
                                      ...ens.map(
                                        (g) => DropdownMenuItem<String?>(
                                          value: g,
                                          child: Text(g),
                                        ),
                                      ),
                                    ],
                                    onChanged: (v) => setState(() {
                                      _filtreEns = v;
                                      _page = 1;
                                    }),
                                  ),
                                ),
                              ],
                            ),
                            searchHintKey: 'admin_ui.seances.search',
                            searchController: _search,
                            onSearchSubmitted: (_) => setState(() => _page = 1),
                            totalCount: total,
                            page: _page,
                            pageSize: _pageSize,
                            onPageChanged: (p) => setState(() => _page = p),
                            columns: [
                              AdminDataColumn(
                                labelKey: 'admin_ui.table.col_index',
                                width: 40,
                                cellBuilder: (_, __, i) =>
                                    Text('${from + i + 1}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_group',
                                width: 100,
                                cellBuilder: (_, row, __) =>
                                    Text('${row['groupe_nom'] ?? '-'}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_subject',
                                cellBuilder: (_, row, __) =>
                                    Text('${row['matiere_nom'] ?? '-'}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_teacher',
                                width: 88,
                                cellBuilder: (_, row, __) =>
                                    Text('${row['enseignant_id'] ?? '-'}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_date',
                                width: 100,
                                cellBuilder: (_, row, __) =>
                                    Text('${row['date'] ?? '-'}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_time',
                                width: 120,
                                cellBuilder: (_, row, __) => Text(
                                  '${row['heure_debut'] ?? ''}-${row['heure_fin'] ?? ''}',
                                ),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_type',
                                width: 88,
                                cellBuilder: (_, row, __) =>
                                    Text('${row['type'] ?? '-'}'),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.table.col_status',
                                width: 120,
                                cellBuilder: (_, row, __) => AdminStatusBadge(
                                  status: '${row['statut'] ?? 'programmee'}',
                                ),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.seances.col_flags',
                                width: 220,
                                cellBuilder: (_, row, __) => _SeanceChips(
                                  row: row,
                                  onToggle: _patchRow,
                                ),
                              ),
                              AdminDataColumn(
                                labelKey: 'admin_ui.table.col_action',
                                width: 88,
                                cellBuilder: (_, row, __) {
                                  final id = '${row['id']}';
                                  return AdminTableIconActions(
                                    onView: () => context.go(
                                      '/admin/presences/$id/marquer',
                                    ),
                                  );
                                },
                              ),
                            ],
                            rows: slice,
                          ),
          ),
        ),
      ],
    );
  }
}

class _SeanceChips extends StatelessWidget {
  const _SeanceChips({required this.row, required this.onToggle});
  final Map<String, dynamic> row;
  final Future<void> Function(Map<String, dynamic> row, Map<String, dynamic> p)
      onToggle;

  @override
  Widget build(BuildContext context) {
    bool b(dynamic v) => v == 1 || v == true;
    final st = '${row['statut'] ?? 'programmee'}';
    final eff = st == 'effectuee' || st == 'effectuée' || b(row['effectuee']);
    final sat = b(row['satisfait']);
    final pay = b(row['payee']);
    final val = b(row['validee']);

    Widget chip(String label, bool sel, VoidCallback onTap) {
      return FilterChip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        selected: sel,
        onSelected: (_) => onTap(),
        selectedColor: AdminUiColors.primary.withValues(alpha: 0.2),
        checkmarkColor: AdminUiColors.primary,
      );
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        chip(
          '✅',
          eff,
          () => onToggle(row, {
            'statut': eff ? 'programmee' : 'effectuee',
          }),
        ),
        chip('😊', sat, () => onToggle(row, {'satisfait': !sat})),
        chip('💰', pay, () => onToggle(row, {'payee': !pay})),
        chip('✔️', val, () => onToggle(row, {'validee': !val})),
      ],
    );
  }
}
