import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/admin/admin_v2/data/repositories/presences_v2_repository.dart';
import 'package:profexcellent/features/admin/admin_v2/providers/presences_v2_provider.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_page_header.dart';

class MarkPresenceScreen extends StatefulWidget {
  const MarkPresenceScreen({super.key, required this.seanceId});
  final String seanceId;

  @override
  State<MarkPresenceScreen> createState() => _MarkPresenceScreenState();
}

class _MarkPresenceScreenState extends State<MarkPresenceScreen>
    with SingleTickerProviderStateMixin {
  final Map<int, String> _status = {};
  final _repo = PresencesV2Repository();
  Map<String, dynamic>? _seance;
  late final AnimationController _successCtrl = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 450));

  @override
  void initState() {
    super.initState();
    _loadSeanceMeta();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted)
        context.read<PresencesV2Provider>().loadSeance(widget.seanceId);
    });
  }

  Future<void> _loadSeanceMeta() async {
    try {
      final d = await _repo.bySeance(widget.seanceId);
      final s = (d['data'] as Map?)?['seance'];
      if (s is Map && mounted) {
        setState(() => _seance = Map<String, dynamic>.from(s));
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _successCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<PresencesV2Provider>();
    if (prov.success) {
      _successCtrl.forward(from: 0);
    }
    int count(String s) {
      var n = 0;
      for (final row in prov.items) {
        final id = (row['etudiant_id'] as num).toInt();
        final st = _status[id] ?? row['statut']?.toString() ?? 'present';
        if (st == s) n++;
      }
      return n;
    }

    final presents = count('present');
    final absents = count('absent');
    final retards = count('retard');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AdminPageHeader(
          titleKey: 'admin_ui.shell.presence_marquer',
          showRefresh: false,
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
                labelKey: 'admin_ui.presences.mark.title_short'),
          ],
        ),
        Expanded(
          child: prov.loading && prov.items.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : prov.items.isEmpty
                  ? AdminEmptyState(
                      icon: Icons.how_to_reg_outlined,
                      title: 'admin_v2.presences.empty_title'.tr(),
                      subtitle: 'admin_v2.presences.empty_subtitle'.tr(),
                    )
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Card(
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side:
                                  const BorderSide(color: AdminUiColors.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Wrap(
                                spacing: 16,
                                runSpacing: 8,
                                children: [
                                  _info('admin_ui.presences.mark.groupe'.tr(),
                                      '${_seance?['groupe_nom'] ?? '-'}'),
                                  _info('admin_ui.presences.mark.matiere'.tr(),
                                      '${_seance?['matiere_nom'] ?? '-'}'),
                                  _info(
                                    'admin_ui.presences.mark.enseignant'.tr(),
                                    '${_seance?['enseignant_nom'] ?? '-'}',
                                  ),
                                  _info('admin_ui.presences.mark.date'.tr(),
                                      '${_seance?['date'] ?? '-'}'),
                                  _info('admin_ui.presences.mark.heure'.tr(),
                                      '${_seance?['heure_debut'] ?? '-'} — ${_seance?['heure_fin'] ?? '-'}'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ProfButton(
                              label: 'admin_v2.presences.tous_presents'.tr(),
                              onPressed: () {
                                for (final row in prov.items) {
                                  _status[(row['etudiant_id'] as num).toInt()] =
                                      'present';
                                }
                                setState(() {});
                              },
                              fullWidth: false,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: prov.items.length,
                            itemBuilder: (_, i) {
                              final row = prov.items[i];
                              final id = (row['etudiant_id'] as num).toInt();
                              final selected = _status[id] ??
                                  (row['statut']?.toString() ?? 'present');
                              final nameStr =
                                  row['etudiant_nom']?.toString() ?? '?';
                              final initial = nameStr.isNotEmpty
                                  ? nameStr[0].toUpperCase()
                                  : '?';
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      CircleAvatar(child: Text(initial)),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${row['etudiant_nom']}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              '${row['numero_etudiant'] ?? ''} · ${row['niveau'] ?? ''}',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color:
                                                    AdminUiColors.sectionLabel,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          _radioChip(
                                            id,
                                            selected,
                                            'present',
                                            '🟢',
                                            'P',
                                          ),
                                          const SizedBox(width: 6),
                                          _radioChip(
                                            id,
                                            selected,
                                            'absent',
                                            '🔴',
                                            'A',
                                          ),
                                          const SizedBox(width: 6),
                                          _radioChip(
                                            id,
                                            selected,
                                            'retard',
                                            '🟡',
                                            'R',
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (prov.success)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 120,
                                  child: Lottie.asset(
                                    'assets/image/json/login.json',
                                    repeat: false,
                                  ),
                                ),
                                ScaleTransition(
                                  scale: Tween(begin: 0.9, end: 1.0).animate(
                                    CurvedAnimation(
                                      parent: _successCtrl,
                                      curve: Curves.easeOutBack,
                                    ),
                                  ),
                                  child: Text(
                                    'admin_ui.presences.mark.success_count'.tr(
                                      namedArgs: {
                                        'n': '${prov.items.length}',
                                      },
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
        ),
        if (prov.items.isNotEmpty && !prov.success)
          Material(
            elevation: 8,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Text(
                          'admin_ui.presences.mark.summary_p'.tr(
                            namedArgs: {'n': '$presents'},
                          ),
                        ),
                        Text(
                          'admin_ui.presences.mark.summary_a'.tr(
                            namedArgs: {'n': '$absents'},
                          ),
                        ),
                        Text(
                          'admin_ui.presences.mark.summary_r'.tr(
                            namedArgs: {'n': '$retards'},
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: AdminUiColors.primary,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: prov.loading
                          ? null
                          : () {
                              final rows = prov.items
                                  .map((e) => {
                                        'etudiant_id': e['etudiant_id'],
                                        'statut': _status[
                                                (e['etudiant_id'] as num)
                                                    .toInt()] ??
                                            e['statut'] ??
                                            'present',
                                      })
                                  .toList();
                              context.read<PresencesV2Provider>().submit(
                                    int.tryParse(widget.seanceId) ?? 0,
                                    rows.cast<Map<String, dynamic>>(),
                                  );
                            },
                      child: Text('admin_ui.presences.mark.validate'.tr()),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _info(String k, String v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(k,
            style: const TextStyle(
                fontSize: 11, color: AdminUiColors.sectionLabel)),
        Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _radioChip(
    int id,
    String selected,
    String value,
    String emoji,
    String short,
  ) {
    final on = selected == value;
    return ChoiceChip(
      label: Text('$emoji $short'),
      selected: on,
      onSelected: (_) => setState(() => _status[id] = value),
    );
  }
}
