import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/pack_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/pack_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class PacksListScreen extends StatefulWidget {
  const PacksListScreen({super.key});

  @override
  State<PacksListScreen> createState() => _PacksListScreenState();
}

class _PacksListScreenState extends State<PacksListScreen> {
  final _packRepo = PackV2Repository();
  String? _niveauFilter;
  bool _publishBase = false;
  int _trashCount = 0;
  bool _settingsLoading = true;

  static const _niveaux = <String?>[
    null,
    'primaire',
    'college',
    'lycee',
    'universite',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadList();
      _loadSettings();
      _loadTrashCount();
    });
  }

  Future<void> _loadSettings() async {
    try {
      final res = await _packRepo.getPackSettingsBase();
      final d = res['data'] as Map?;
      final v = d?['publish_base'] == true;
      if (mounted) {
        setState(() {
          _publishBase = v;
          _settingsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _settingsLoading = false);
    }
  }

  Future<void> _loadTrashCount() async {
    try {
      final res = await _packRepo.trashStats();
      final d = res['data'] as Map?;
      final n = (d?['trash_count'] as num?)?.toInt() ?? 0;
      if (mounted) setState(() => _trashCount = n);
    } catch (_) {}
  }

  void _loadList() {
    final q = <String, dynamic>{'exclude_categorie': 'frais'};
    if (_niveauFilter != null) {
      q['niveau_group'] = _niveauFilter!;
    }
    context.read<PackV2Provider>().load(query: q);
  }

  Future<void> _setPublishBase(bool v) async {
    setState(() => _publishBase = v);
    try {
      await _packRepo.updatePackSettingsBase(v);
    } catch (_) {
      if (mounted) {
        setState(() => _publishBase = !v);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('app.error.server'.tr())),
        );
      }
    }
  }

  Future<void> _openTrash() async {
    List<Map<String, dynamic>> trashed = [];
    try {
      final res = await _packRepo.list(
        query: const {'trashed': '1', 'exclude_categorie': 'frais'},
      );
      final raw = res['data'];
      if (raw is Map && raw['packs'] is List) {
        trashed = (raw['packs'] as List)
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
    } catch (_) {}

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.45,
        maxChildSize: 0.9,
        minChildSize: 0.3,
        builder: (_, scroll) => Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'admin_ui.plans.trash_title'.tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: trashed.isEmpty
                    ? Center(child: Text('admin_ui.plans.trash_empty'.tr()))
                    : ListView.builder(
                        controller: scroll,
                        itemCount: trashed.length,
                        itemBuilder: (_, i) {
                          final r = trashed[i];
                          final id = '${r['id']}';
                          return ListTile(
                            title: Text('${r['nom'] ?? '-'}'),
                            trailing: TextButton(
                              onPressed: () async {
                                try {
                                  await _packRepo.restorePack(id);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  _loadList();
                                  _loadTrashCount();
                                } catch (_) {}
                              },
                              child: Text('admin_ui.plans.restore'.tr()),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PackV2Provider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.plans_list',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.plans.breadcrumb'),
          ],
          onRefresh: () async {
            await _loadSettings();
            await _loadTrashCount();
            _loadList();
          },
          actions: [
            FilledButton.icon(
              onPressed: () => context.go('/admin/packs/new'),
              icon: const Icon(Icons.add, size: 20),
              label: Text('admin_ui.nav.plan_create'.tr()),
            ),
          ],
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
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
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'admin_ui.plans.publish_base_hint'.tr(),
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ),
                      if (_settingsLoading)
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        Switch(
                          value: _publishBase,
                          activeThumbColor: AdminUiColors.primary,
                          onChanged: _setPublishBase,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('nivfil_$_niveauFilter'),
                      initialValue: _niveauFilter,
                      decoration: InputDecoration(
                        labelText: 'admin_ui.plans.filter_level'.tr(),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text('admin_ui.filters.all'.tr()),
                        ),
                        for (final n in _niveaux.skip(1))
                          DropdownMenuItem<String?>(
                            value: n,
                            child: Text('packs.niveaux.$n'.tr()),
                          ),
                      ],
                      onChanged: (v) {
                        setState(() => _niveauFilter = v);
                        _loadList();
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _openTrash,
                    icon: Badge(
                      label: Text('$_trashCount'),
                      isLabelVisible: _trashCount > 0,
                      child: const Icon(Icons.delete_outline),
                    ),
                    label: Text('admin_ui.plans.trash'.tr()),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (prov.loading && prov.items.isEmpty)
                const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              else if (prov.items.isEmpty)
                AdminEmptyState(
                  icon: Icons.layers_outlined,
                  title: 'admin_v2.packs.empty_title'.tr(),
                  subtitle: 'admin_v2.packs.empty_subtitle'.tr(),
                )
              else
                _PlansTable(
                  rows: prov.items,
                  onView: (id) => context.go('/admin/packs/$id'),
                  onEdit: (id) => context.go('/admin/packs/$id/edit'),
                  onDelete: (id) async {
                    final ok = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: Text('app.confirm'.tr()),
                            content: Text('admin_ui.packs.delete_confirm'.tr()),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: Text('app.cancel'.tr()),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: Text('app.delete'.tr()),
                              ),
                            ],
                          ),
                        ) ??
                        false;
                    if (!ok || !context.mounted) return;
                    try {
                      await _packRepo.delete(id);
                      _loadList();
                      _loadTrashCount();
                    } catch (_) {}
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlansTable extends StatelessWidget {
  const _PlansTable({
    required this.rows,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  final List<Map<String, dynamic>> rows;
  final void Function(String id) onView;
  final void Function(String id) onEdit;
  final void Function(String id) onDelete;

  String _planTypeLabel(String? t) {
    switch (t) {
      case 'yearly':
        return 'admin_ui.plans.type_yearly'.tr();
      case 'quarterly':
        return 'admin_ui.plans.type_quarterly'.tr();
      case 'lifetime':
        return 'admin_ui.plans.type_lifetime'.tr();
      case 'semester':
        return 'admin_ui.plans.type_semester'.tr();
      case 'monthly':
      default:
        return 'admin_ui.plans.type_monthly'.tr();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AdminUiColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(AdminUiColors.tableHeader),
          dataRowMinHeight: 52,
          headingTextStyle: const TextStyle(
            color: AdminUiColors.tableHeaderText,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          dataRowColor: WidgetStateProperty.resolveWith((states) {
            final i = states.contains(WidgetState.selected) ? 0 : 0;
            return i % 2 == 0
                ? const Color(0xFFFFFFFF)
                : const Color(0xFFF9FAFB);
          }),
          columns: [
            DataColumn(label: Text('admin_ui.plans.col_hash'.tr())),
            DataColumn(label: Text('admin_ui.plans.col_title'.tr())),
            DataColumn(label: Text('admin_ui.plans.col_price'.tr())),
            DataColumn(label: Text('admin_ui.plans.col_plan'.tr())),
            DataColumn(label: Text('admin_ui.plans.col_status'.tr())),
            DataColumn(label: Text('admin_ui.table.col_action'.tr())),
          ],
          rows: [
            for (var idx = 0; idx < rows.length; idx++)
              DataRow(
                color: WidgetStateProperty.all(
                  idx.isEven
                      ? const Color(0xFFFFFFFF)
                      : const Color(0xFFF9FAFB),
                ),
                cells: [
                  DataCell(Text(
                      '${rows[idx]['public_code'] ?? '#${rows[idx]['id']}'}')),
                  DataCell(Text(
                    '${rows[idx]['nom'] ?? '-'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  )),
                  DataCell(Text(
                    '${rows[idx]['prix'] ?? 0} MAD',
                  )),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _planTypeLabel(
                            '${rows[idx]['plan_type'] ?? 'monthly'}'),
                        style: const TextStyle(
                          color: Color(0xFF15803D),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        Icon(
                          (rows[idx]['is_active'] == 1 ||
                                  rows[idx]['is_active'] == true)
                              ? Icons.circle
                              : Icons.circle_outlined,
                          size: 12,
                          color: (rows[idx]['is_active'] == 1 ||
                                  rows[idx]['is_active'] == true)
                              ? const Color(0xFF22C55E)
                              : const Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          (rows[idx]['is_active'] == 1 ||
                                  rows[idx]['is_active'] == true)
                              ? 'admin_ui.plans.status_active'.tr()
                              : 'admin_ui.plans.status_inactive'.tr(),
                          style: const TextStyle(fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'admin_ui.actions.view'.tr(),
                          icon: Icon(
                            Icons.visibility_outlined,
                            color: AdminUiColors.primary,
                            size: 20,
                          ),
                          onPressed: () => onView('${rows[idx]['id']}'),
                        ),
                        IconButton(
                          tooltip: 'admin_ui.actions.edit'.tr(),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Color(0xFFF59E0B),
                            size: 20,
                          ),
                          onPressed: () => onEdit('${rows[idx]['id']}'),
                        ),
                        IconButton(
                          tooltip: 'admin_ui.actions.delete'.tr(),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Color(0xFFEF4444),
                            size: 20,
                          ),
                          onPressed: () => onDelete('${rows[idx]['id']}'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
