import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_error_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/utils/export_file_handler.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/groupes_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/presences_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/export_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_data_table.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class PresenceRapportScreen extends StatefulWidget {
  const PresenceRapportScreen({super.key, this.embedded = false});

  /// When true, only the report body is built (no page header); for tabs hub.
  final bool embedded;

  @override
  State<PresenceRapportScreen> createState() => _PresenceRapportScreenState();
}

class _PresenceRapportScreenState extends State<PresenceRapportScreen> {
  final _repo = PresencesV2Repository();
  final _groupesRepo = GroupesV2Repository();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _groupes = [];
  int _month = DateTime.now().month;
  int _year = DateTime.now().year;
  int? _groupeId = 1;

  @override
  void initState() {
    super.initState();
    _loadGroupes();
  }

  Future<void> _loadGroupes() async {
    try {
      final g = await _groupesRepo.list(query: {'per_page': 200, 'page': 1});
      final raw = g['data'];
      final list = raw is List
          ? raw.map((e) => Map<String, dynamic>.from(e as Map)).toList()
          : <Map<String, dynamic>>[];
      if (mounted) {
        setState(() {
          _groupes = list;
          if (_groupeId == null && list.isNotEmpty) {
            _groupeId = (list.first['id'] as num?)?.toInt();
          }
        });
      }
    } catch (_) {}
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.rapport(query: {
        'groupe_id': _groupeId ?? 1,
        'mois': _month,
        'annee': _year,
      });
      final raw = (data['data'] as Map?)?['items'];
      _items = raw is List
          ? raw.cast<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
    } catch (_) {
      _error = 'app.error.server';
    }
    setState(() => _loading = false);
  }

  Color? _rowColor(Map<String, dynamic> row) {
    final rate = (row['taux_presence'] as num?)?.toDouble() ?? 0;
    if (rate > 80) return const Color(0xFFDCFCE7);
    if (rate >= 60) return const Color(0xFFFEF9C3);
    return const Color(0xFFFEE2E2);
  }

  Future<void> _exportMonthlyPdf(BuildContext context) async {
    try {
      final file = await context.read<ExportV2Provider>().run(
            () => context.read<ExportV2Provider>().repo.getPresencesPdf(
              query: {
                'groupe_id': _groupeId ?? 1,
                'mois': _month,
                'annee': _year,
              },
            ),
          );
      await ExportFileHandler.saveOrShare(file);
    } catch (_) {}
  }

  Future<void> _exportMonthlyExcel(BuildContext context) async {
    try {
      final file = await context.read<ExportV2Provider>().run(
            () => context.read<ExportV2Provider>().repo.getPresencesExcel(
              query: {
                'groupe_id': _groupeId ?? 1,
                'mois': _month,
                'annee': _year,
              },
            ),
          );
      await ExportFileHandler.saveOrShare(file);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    double avg = 0;
    var pres = 0;
    var abs = 0;
    for (final r in _items) {
      avg += (r['taux_presence'] as num?)?.toDouble() ?? 0;
      pres += (r['present_count'] as num?)?.toInt() ?? 0;
      abs += (r['absent_count'] as num?)?.toInt() ?? 0;
    }
    if (_items.isNotEmpty) avg /= _items.length;

    final pad = widget.embedded
        ? const EdgeInsets.only(bottom: 8)
        : const EdgeInsets.fromLTRB(20, 0, 20, 20);

    final body = Padding(
      padding: pad,
      child: _loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.table)
          : _error != null
              ? AdminErrorState(
                  title: 'app.error.generic'.tr(),
                  onRetry: _load,
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.embedded) ...[
                      Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _exportMonthlyPdf(context),
                              icon:
                                  const Icon(Icons.download_outlined, size: 20),
                              label: Text(
                                  'presences_absence.monthly.download_report'
                                      .tr()),
                              style: FilledButton.styleFrom(
                                backgroundColor: AdminUiColors.success,
                                foregroundColor: const Color(0xFFFFFFFF),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _exportMonthlyExcel(context),
                              icon: const Icon(Icons.table_chart_outlined,
                                  size: 20),
                              label: Text('export.excel'.tr()),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: 200,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey('g_$_groupeId'),
                            initialValue: _groupeId,
                            decoration: InputDecoration(
                              labelText:
                                  'admin_ui.presences.rapport.groupe'.tr(),
                            ),
                            items: _groupes
                                .map(
                                  (g) => DropdownMenuItem<int>(
                                    value: (g['id'] as num?)?.toInt(),
                                    child: Text('${g['nom']}'),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              setState(() => _groupeId = v);
                              _load();
                            },
                          ),
                        ),
                        SizedBox(
                          width: 140,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey('m_$_month'),
                            initialValue: _month,
                            decoration: InputDecoration(
                              labelText: 'admin_ui.paiements.filter_month'.tr(),
                            ),
                            items: List.generate(
                              12,
                              (i) => DropdownMenuItem(
                                value: i + 1,
                                child: Text('${i + 1}'),
                              ),
                            ),
                            onChanged: (v) {
                              setState(() => _month = v ?? _month);
                              _load();
                            },
                          ),
                        ),
                        SizedBox(
                          width: 120,
                          child: DropdownButtonFormField<int>(
                            key: ValueKey('y_$_year'),
                            initialValue: _year,
                            decoration: InputDecoration(
                              labelText: 'admin_ui.paiements.filter_year'.tr(),
                            ),
                            items: [
                              for (var y = DateTime.now().year - 2;
                                  y <= DateTime.now().year + 1;
                                  y++)
                                DropdownMenuItem(
                                  value: y,
                                  child: Text('$y'),
                                ),
                            ],
                            onChanged: (v) {
                              setState(() => _year = v ?? _year);
                              _load();
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: ProfCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'admin_ui.presences.rapport.avg'.tr(),
                                ),
                                Text(
                                  '${avg.toStringAsFixed(0)}%',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                    color: AdminUiColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ProfCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'admin_ui.presences.rapport.presents'.tr(),
                                ),
                                Text(
                                  '$pres',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ProfCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'admin_ui.presences.rapport.absents'.tr(),
                                ),
                                Text(
                                  '$abs',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 22,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _items.isEmpty
                          ? AdminEmptyState(
                              icon: Icons.table_rows_outlined,
                              title: 'admin_v2.presences.empty_title'.tr(),
                              subtitle:
                                  'admin_v2.presences.empty_subtitle'.tr(),
                            )
                          : AdminDataTable(
                              rowBackgroundColor: (i, row) => _rowColor(row),
                              columns: [
                                AdminDataColumn(
                                  labelKey: 'admin_ui.table.col_index',
                                  width: 48,
                                  cellBuilder: (_, __, i) => Text('${i + 1}'),
                                ),
                                AdminDataColumn(
                                  labelKey: 'admin_ui.etudiants.col_numero',
                                  cellBuilder: (_, row, __) => Text(
                                    '${row['numero_etudiant'] ?? row['numero'] ?? '-'}',
                                  ),
                                ),
                                AdminDataColumn(
                                  labelKey: 'admin_ui.etudiants.col_name',
                                  cellBuilder: (_, row, __) => Text(
                                    '${row['etudiant_nom'] ?? row['nom'] ?? '-'}',
                                  ),
                                ),
                                AdminDataColumn(
                                  labelKey: 'admin_ui.presences.rapport.col_p',
                                  cellBuilder: (_, row, __) => Text(
                                    '${row['present_count'] ?? 0}',
                                  ),
                                ),
                                AdminDataColumn(
                                  labelKey: 'admin_ui.presences.rapport.col_a',
                                  cellBuilder: (_, row, __) => Text(
                                    '${row['absent_count'] ?? 0}',
                                  ),
                                ),
                                AdminDataColumn(
                                  labelKey: 'admin_ui.presences.rapport.col_r',
                                  cellBuilder: (_, row, __) => Text(
                                    '${row['retard_count'] ?? 0}',
                                  ),
                                ),
                                AdminDataColumn(
                                  labelKey:
                                      'admin_ui.presences.rapport.col_rate',
                                  cellBuilder: (_, row, __) {
                                    final rate = (row['taux_presence'] as num?)
                                            ?.toDouble() ??
                                        0;
                                    return Text(
                                      '${rate.toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    );
                                  },
                                ),
                              ],
                              rows: _items,
                            ),
                    ),
                  ],
                ),
    );

    if (widget.embedded) {
      return body;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.presence_rapport',
          breadcrumb: const [
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.breadcrumb.dashboard',
              path: '/admin/dashboard',
            ),
            AdminBreadcrumbItem(
              labelKey: 'admin_ui.presences.mark.breadcrumb',
              path: '/admin/etudiants/presences',
            ),
            AdminBreadcrumbItem(
                labelKey: 'admin_ui.presences.rapport.breadcrumb'),
          ],
          onRefresh: _load,
          actions: [
            IconButton(
              tooltip: 'export.pdf'.tr(),
              onPressed: () async {
                try {
                  final file = await context.read<ExportV2Provider>().run(
                        () => context
                            .read<ExportV2Provider>()
                            .repo
                            .getPresencesPdf(
                          query: {
                            'groupe_id': _groupeId ?? 1,
                            'mois': _month,
                            'annee': _year,
                          },
                        ),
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
                            .getPresencesExcel(
                          query: {
                            'groupe_id': _groupeId ?? 1,
                            'mois': _month,
                            'annee': _year,
                          },
                        ),
                      );
                  await ExportFileHandler.saveOrShare(file);
                } catch (_) {}
              },
              icon: const Icon(Icons.table_chart_outlined),
            ),
          ],
        ),
        Expanded(child: body),
      ],
    );
  }
}
