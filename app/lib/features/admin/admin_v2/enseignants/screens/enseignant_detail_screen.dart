import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/enseignants_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_max_width_body.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_section_header.dart';

class EnseignantDetailScreen extends StatefulWidget {
  const EnseignantDetailScreen({super.key, required this.id});
  final String id;

  @override
  State<EnseignantDetailScreen> createState() => _EnseignantDetailScreenState();
}

class _EnseignantDetailScreenState extends State<EnseignantDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab = TabController(length: 3, vsync: this);
  final _repo = EnseignantsV2Repository();
  Map<String, dynamic>? _envelope;
  bool _loading = true;
  List<Map<String, dynamic>> _seances = [];
  List<Map<String, dynamic>> _etudiants = [];
  bool _loadingPlanning = false;
  bool _loadingEtudiants = false;
  String _weekStart = '';

  @override
  void initState() {
    super.initState();
    _weekStart = _mondayIso(DateTime.now());
    _load();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  String _mondayIso(DateTime d) {
    final diff = d.weekday - DateTime.monday;
    final mon = DateTime(d.year, d.month, d.day).subtract(Duration(days: diff));
    return mon.toIso8601String().split('T').first;
  }

  Map<String, dynamic>? _unwrapData(Map<String, dynamic>? res) {
    final d = res?['data'];
    if (d is Map<String, dynamic>) return d;
    if (d is Map) return Map<String, dynamic>.from(d);
    return null;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _repo.detail(widget.id);
      if (!mounted) return;
      setState(() {
        _envelope = data;
        _loading = false;
        _loadingPlanning = true;
        _loadingEtudiants = true;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadingPlanning = true;
          _loadingEtudiants = true;
        });
      }
    }
    if (!mounted) return;
    await Future.wait([_loadPlanning(), _loadEtudiants()]);
  }

  Future<void> _loadPlanning() async {
    try {
      final res = await _repo.planning(widget.id, weekStart: _weekStart);
      final inner = _unwrapData(Map<String, dynamic>.from(res));
      final raw = inner?['seances'];
      _seances = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
      final ws = inner?['week_start'];
      if (ws != null && '$ws'.isNotEmpty) {
        _weekStart = '$ws'.split('T').first;
      }
    } catch (_) {
      _seances = [];
    }
    if (mounted) setState(() => _loadingPlanning = false);
  }

  Future<void> _loadEtudiants() async {
    try {
      final res = await _repo.etudiantsByEnseignant(widget.id);
      final inner = _unwrapData(Map<String, dynamic>.from(res));
      final raw = inner?['etudiants'];
      _etudiants = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : [];
    } catch (_) {
      _etudiants = [];
    }
    if (mounted) setState(() => _loadingEtudiants = false);
  }

  void _shiftWeek(int delta) {
    final base = DateTime.tryParse(_weekStart) ?? DateTime.now();
    final next = base.add(Duration(days: 7 * delta));
    _weekStart = _mondayIso(next);
    setState(() => _loadingPlanning = true);
    _loadPlanning();
  }

  String _initials(String displayName) {
    final t = displayName.trim();
    if (t.isEmpty) return '?';
    final p = t.split(RegExp(r'\s+'));
    if (p.length >= 2 && p[0].isNotEmpty && p[1].isNotEmpty) {
      return '${p[0][0]}${p[1][0]}'.toUpperCase();
    }
    return t[0].toUpperCase();
  }

  Future<void> _confirmDelete() async {
    final router = GoRouter.of(context);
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
    if (!ok || !context.mounted) return;
    try {
      await _repo.delete(widget.id);
      if (!context.mounted) return;
      router.go('/admin/enseignants');
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.error.generic'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Column(
        children: [
          Expanded(
            child: ProfSkeletonLoader(variant: ProfSkeletonVariant.profile),
          ),
        ],
      );
    }
    final data = _unwrapData(_envelope);
    final ens = data?['enseignant'] as Map?;
    if (ens == null) {
      return Column(
        children: [
          Expanded(
            child: AdminErrorState(
              title: 'app.error.generic'.tr(),
              subtitle: 'admin_v2.enseignants.empty_subtitle'.tr(),
              onRetry: _load,
            ),
          ),
        ],
      );
    }
    final name = '${ens['nom'] ?? ''} ${ens['prenom'] ?? ''}'.trim().isEmpty
        ? '—'
        : '${ens['nom'] ?? ''} ${ens['prenom'] ?? ''}'.trim();
    final st = '${ens['status'] ?? ens['statut'] ?? 'active'}';
    final assign = data?['assignations'];
    final assignList = assign is List
        ? assign.map((e) => Map<String, dynamic>.from(e as Map)).toList()
        : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.enseignant_detail',
          showRefresh: true,
          onRefresh: _load,
          breadcrumb: [
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            const AdminBreadcrumbItem(
              labelKey: 'admin_ui.nav.teachers_subjects',
              path: '/admin/enseignants',
            ),
            AdminBreadcrumbItem(rawLabel: name),
          ],
          actions: [
            IconButton(
              tooltip: 'admin_ui.actions.edit'.tr(),
              onPressed: () =>
                  context.go('/admin/enseignants/${widget.id}/edit'),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'admin_ui.actions.delete'.tr(),
              onPressed: _confirmDelete,
              icon: const Icon(Icons.delete_outline),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, AdminUiSpacing.md),
          child: AdminMaxWidthBody(
            child: Container(
              padding: const EdgeInsets.all(AdminUiSpacing.lg),
              decoration: BoxDecoration(
                color: AdminUiColors.bgCard,
                borderRadius: BorderRadius.circular(AdminUiRadius.lg),
                border: Border.all(color: AdminUiColors.border),
                boxShadow: AdminUiShadows.card,
              ),
              child: LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth > 720;
                  final initials = _initials(name);
                  return wide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 36,
                              backgroundColor: AdminUiColors.primaryLight,
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: AdminUiColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            const SizedBox(width: AdminUiSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: AdminUiColors.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      Chip(
                                        label: Text(
                                          '${ens['email'] ?? '—'}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          '${ens['specialite'] ?? '—'}',
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            AdminStatusBadge(status: st),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 36,
                                  backgroundColor: AdminUiColors.primaryLight,
                                  child: Text(
                                    initials,
                                    style: const TextStyle(
                                      color: AdminUiColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AdminUiSpacing.md),
                                Expanded(
                                  child: Text(
                                    name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AdminUiSpacing.sm),
                            AdminStatusBadge(status: st),
                          ],
                        );
                },
              ),
            ),
          ),
        ),
        Material(
          color: AdminUiColors.bgCard,
          child: TabBar(
            controller: _tab,
            labelColor: AdminUiColors.primary,
            unselectedLabelColor: AdminUiColors.textSecondary,
            indicatorColor: AdminUiColors.primary,
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
            tabs: [
              Tab(text: 'admin_v2.enseignants.tabs.profil'.tr()),
              Tab(text: 'admin_v2.enseignants.tabs.planning'.tr()),
              Tab(text: 'admin_v2.enseignants.tabs.etudiants'.tr()),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _ProfilTab(
                ens: Map<String, dynamic>.from(ens),
                assignations: assignList,
              ),
              _PlanningTab(
                loading: _loadingPlanning,
                weekStart: _weekStart,
                seances: _seances,
                onPrev: () => _shiftWeek(-1),
                onNext: () => _shiftWeek(1),
              ),
              _EtudiantsTab(loading: _loadingEtudiants, rows: _etudiants),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfilTab extends StatelessWidget {
  const _ProfilTab({
    required this.ens,
    required this.assignations,
  });
  final Map<String, dynamic> ens;
  final List<Map<String, dynamic>> assignations;

  String _formatSalaire(Map<String, dynamic> e) {
    final raw = e['salaire'];
    if (raw == null) return '—';
    final s = '$raw'.trim();
    if (s.isEmpty) return '—';
    final mode = '${e['salaire_mode'] ?? 'mensuel'}'.toLowerCase();
    final suffix = mode == 'horaire'
        ? 'admin_ui.enseignant_detail.salaire_suffix_horaire'.tr()
        : 'admin_ui.enseignant_detail.salaire_suffix_mensuel'.tr();
    return '$s $suffix';
  }

  Widget _cell(String k, String v) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AdminUiColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              k,
              style: const TextStyle(
                fontSize: 12,
                color: AdminUiColors.sectionLabel,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              v,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, AdminUiSpacing.md, 20, 20),
      child: AdminMaxWidthBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AdminSectionHeader(
              titleKey: 'admin_ui.enseignant_detail.section_contact',
              icon: Icons.contact_mail_outlined,
            ),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 720;
                final row1 = [
                  _cell('auth.email'.tr(), '${ens['email'] ?? '—'}'),
                  _cell(
                    'admin_v2.enseignants.telephone'.tr(),
                    '${ens['telephone'] ?? '—'}',
                  ),
                ];
                if (!wide) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      row1[0],
                      const SizedBox(height: 8),
                      row1[1],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: row1[0]),
                    const SizedBox(width: 12),
                    Expanded(child: row1[1]),
                  ],
                );
              },
            ),
            const SizedBox(height: AdminUiSpacing.lg),
            AdminSectionHeader(
              titleKey: 'admin_ui.enseignant_detail.section_pro',
              icon: Icons.work_outline,
            ),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 720;
                final row2 = [
                  _cell(
                    'admin_v2.enseignants.specialite'.tr(),
                    '${ens['specialite'] ?? '—'}',
                  ),
                  _cell(
                    'admin_ui.enseignant_detail.salaire'.tr(),
                    _formatSalaire(ens),
                  ),
                  _cell(
                    'admin_ui.enseignant_detail.contrat'.tr(),
                    '${ens['contrat_type'] ?? '—'}',
                  ),
                ];
                if (!wide) {
                  return Column(
                    children: [
                      row2[0],
                      const SizedBox(height: 8),
                      row2[1],
                      const SizedBox(height: 8),
                      row2[2],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: row2[0]),
                    const SizedBox(width: 12),
                    Expanded(child: row2[1]),
                    const SizedBox(width: 12),
                    Expanded(child: row2[2]),
                  ],
                );
              },
            ),
            const SizedBox(height: AdminUiSpacing.lg),
            AdminSectionHeader(
              titleKey: 'admin_ui.enseignant_detail.section_assign',
              icon: Icons.link_outlined,
            ),
            if (assignations.isEmpty)
              Text(
                'admin_ui.enseignant_detail.assign_empty'.tr(),
                style: TextStyle(color: Theme.of(context).hintColor),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: assignations.map((a) {
                  return Chip(
                    avatar: const Icon(Icons.menu_book_outlined, size: 18),
                    label: Text(
                      '${a['matiere_nom'] ?? '—'} · ${a['niveau_nom'] ?? '—'}',
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _PlanningTab extends StatelessWidget {
  const _PlanningTab({
    required this.loading,
    required this.weekStart,
    required this.seances,
    required this.onPrev,
    required this.onNext,
  });
  final bool loading;
  final String weekStart;
  final List<Map<String, dynamic>> seances;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    if (loading && seances.isEmpty) {
      return const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, AdminUiSpacing.md, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_left),
                tooltip: 'admin_ui.emploi.prev_week'.tr(),
              ),
              Expanded(
                child: Text(
                  weekStart,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
                tooltip: 'admin_ui.emploi.next_week'.tr(),
              ),
            ],
          ),
          Expanded(
            child: seances.isEmpty
                ? AdminEmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'admin_ui.enseignant_detail.planning_empty'.tr(),
                    subtitle:
                        'admin_ui.enseignant_detail.planning_empty_sub'.tr(),
                  )
                : AdminDataTable(
                    columns: [
                      AdminDataColumn(
                        labelKey: 'admin_ui.enseignant_detail.col_date',
                        width: 110,
                        cellBuilder: (_, row, __) =>
                            Text('${row['date'] ?? '—'}'),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.enseignant_detail.col_heure',
                        width: 100,
                        cellBuilder: (_, row, __) => Text(
                          '${row['heure_debut'] ?? '—'}',
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.groupes.col_nom',
                        cellBuilder: (_, row, __) => Text(
                          '${row['groupe_nom'] ?? '—'}',
                        ),
                      ),
                      AdminDataColumn(
                        labelKey: 'admin_ui.seances.col_subject',
                        cellBuilder: (_, row, __) => Text(
                          '${row['matiere_nom'] ?? '—'}',
                        ),
                      ),
                    ],
                    rows: seances,
                  ),
          ),
        ],
      ),
    );
  }
}

class _EtudiantsTab extends StatelessWidget {
  const _EtudiantsTab({
    required this.loading,
    required this.rows,
  });
  final bool loading;
  final List<Map<String, dynamic>> rows;

  @override
  Widget build(BuildContext context) {
    if (loading && rows.isEmpty) {
      return const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem);
    }
    if (rows.isEmpty) {
      return AdminEmptyState(
        icon: Icons.school_outlined,
        title: 'admin_ui.enseignant_detail.etudiants_empty'.tr(),
        subtitle: 'admin_ui.enseignant_detail.etudiants_empty_sub'.tr(),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, AdminUiSpacing.md, 20, 20),
      child: AdminDataTable(
        columns: [
          AdminDataColumn(
            labelKey: 'admin_ui.etudiants.col_numero',
            width: 120,
            cellBuilder: (_, row, __) =>
                Text('${row['numero_etudiant'] ?? '—'}'),
          ),
          AdminDataColumn(
            labelKey: 'admin_ui.etudiants.col_name',
            cellBuilder: (_, row, __) => Text(
              '${row['nom'] ?? ''} ${row['prenom'] ?? ''}'.trim(),
            ),
          ),
          AdminDataColumn(
            labelKey: 'admin_ui.table.col_status',
            width: 120,
            cellBuilder: (_, row, __) =>
                AdminStatusBadge(status: '${row['status'] ?? 'actif'}'),
          ),
        ],
        rows: rows,
      ),
    );
  }
}
