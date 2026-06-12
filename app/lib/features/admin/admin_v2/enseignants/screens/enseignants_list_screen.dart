import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/enseignants_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class EnseignantsListScreen extends StatefulWidget {
  const EnseignantsListScreen({super.key});

  @override
  State<EnseignantsListScreen> createState() => _EnseignantsListScreenState();
}

class _EnseignantsListScreenState extends State<EnseignantsListScreen> {
  final _search = TextEditingController();
  final _repo = EnseignantsV2Repository();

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
    return context.read<EnseignantsV2Provider>().load(
      query: {
        'page': page,
        'per_page': EnseignantsV2Provider.perPage,
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
      },
    );
  }

  String _peId(dynamic id) {
    final n = int.tryParse('$id') ?? 0;
    return 'PE-${n.toString().padLeft(6, '0')}';
  }

  String _statusRaw(Map<String, dynamic> row) {
    return '${row['status'] ?? row['statut'] ?? 'active'}';
  }

  String _initials(String name) {
    final t = name.trim();
    if (t.isEmpty) return '?';
    final p = t.split(RegExp(r'\s+'));
    if (p.length >= 2 && p[0].isNotEmpty && p[1].isNotEmpty) {
      return '${p[0][0]}${p[1][0]}'.toUpperCase();
    }
    return t[0].toUpperCase();
  }

  List<String> _matiereNoms(Map<String, dynamic> row) {
    final m = row['matieres'];
    if (m is! List) return [];
    final out = <String>[];
    for (final e in m) {
      if (e is Map && e['nom'] != null) {
        out.add('${e['nom']}');
      }
    }
    return out;
  }

  Widget _matiereChips(Map<String, dynamic> row) {
    final noms = _matiereNoms(row);
    if (noms.isEmpty) {
      return Text(
        '—',
        style: TextStyle(color: Theme.of(context).hintColor),
      );
    }
    final show = noms.take(2).toList();
    final more = noms.length - show.length;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        ...show.map(
          (n) => Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AdminUiColors.primaryLight,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                  color: AdminUiColors.primary.withValues(alpha: 0.35)),
            ),
            child: Text(
              n,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AdminUiColors.primary,
              ),
            ),
          ),
        ),
        if (more > 0)
          Text(
            '+$more',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AdminUiColors.sectionLabel,
            ),
          ),
      ],
    );
  }

  Widget _avatarName(Map<String, dynamic> row) {
    final name = '${row['nom'] ?? ''} ${row['prenom'] ?? ''}'.trim();
    final photo = '${row['photo'] ?? ''}'.trim();
    final initials = _initials(name);
    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AdminUiColors.primaryLight,
          backgroundImage:
              photo.startsWith('http') ? NetworkImage(photo) : null,
          child: photo.startsWith('http')
              ? null
              : Text(
                  initials,
                  style: const TextStyle(
                    color: AdminUiColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            name.isEmpty ? '—' : name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(String id) async {
    final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('admin_ui.form.delete'.tr()),
            content: Text('admin_ui.enseignants.delete_confirm'.tr()),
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
          SnackBar(content: Text('admin_ui.enseignants.deleted_ok'.tr())),
        );
        await _load(page: context.read<EnseignantsV2Provider>().currentPage);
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
    final prov = context.watch<EnseignantsV2Provider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.enseignants',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(labelKey: 'admin_ui.nav.teachers_subjects'),
            AdminBreadcrumbItem(labelKey: 'admin_ui.shell.enseignants'),
          ],
          onRefresh: () => _load(page: prov.currentPage),
          actions: [
            const SizedBox(width: 12),
            FilledButton.icon(
              onPressed: () => context.go('/admin/enseignants/new'),
              icon: const Icon(Icons.person_add, size: 20),
              label: Text('admin_ui.shell.enseignant_new'.tr()),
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
                        icon: Icons.groups_2_outlined,
                        title: 'admin_v2.enseignants.empty_title'.tr(),
                        subtitle: 'admin_v2.enseignants.empty_subtitle'.tr(),
                      )
                    : AdminDataTable(
                        searchHintKey: 'admin_ui.enseignants.search',
                        searchController: _search,
                        onSearchSubmitted: (_) => _load(page: 1),
                        onRowTap: (_, row) =>
                            context.go('/admin/enseignants/${row['id']}'),
                        columns: [
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_index',
                            width: 48,
                            cellBuilder: (_, __, i) => Text(
                              '${(prov.currentPage - 1) * EnseignantsV2Provider.perPage + i + 1}',
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_id',
                            width: 112,
                            cellBuilder: (_, row, __) => Text(_peId(row['id'])),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.enseignants.col_teacher',
                            cellBuilder: (_, row, __) => _avatarName(row),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.enseignants.col_specialite',
                            width: 140,
                            cellBuilder: (_, row, __) => Text(
                              '${row['specialite'] ?? '—'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.enseignants.col_matieres',
                            width: 220,
                            cellBuilder: (_, row, __) => _matiereChips(row),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.enseignants.col_contrat',
                            width: 110,
                            cellBuilder: (_, row, __) => Text(
                              '${row['contrat_type'] ?? '—'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_status',
                            width: 120,
                            cellBuilder: (_, row, __) => AdminStatusBadge(
                              status: _statusRaw(row),
                            ),
                          ),
                          AdminDataColumn(
                            labelKey: 'admin_ui.table.col_action',
                            width: 120,
                            cellBuilder: (_, row, __) {
                              final id = '${row['id']}';
                              return AdminTableIconActions(
                                onView: () =>
                                    context.go('/admin/enseignants/$id'),
                                onEdit: () =>
                                    context.go('/admin/enseignants/$id/edit'),
                                onDelete: () => _confirmDelete(id),
                              );
                            },
                          ),
                        ],
                        rows: prov.items,
                        totalCount: prov.total,
                        page: prov.currentPage,
                        pageSize: EnseignantsV2Provider.perPage,
                        onPageChanged: (p) => _load(page: p),
                      ),
          ),
        ),
      ],
    );
  }
}
