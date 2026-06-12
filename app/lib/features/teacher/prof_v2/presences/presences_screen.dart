import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class PresencesScreen extends StatefulWidget {
  const PresencesScreen({super.key});

  @override
  State<PresencesScreen> createState() => _PresencesScreenState();
}

class _PresencesScreenState extends State<PresencesScreen> {
  String _filterGroupe = '';
  String _filterStatut = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final p = context.read<ProfV2Provider>();
      p.loadPresences();
      p.loadGroupes();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    final groupes = p.groupes;
    var presences = p.presences;

    if (_filterGroupe.isNotEmpty) {
      presences = presences
          .where((pr) => '${pr['groupe_id']}' == _filterGroupe)
          .toList();
    }
    if (_filterStatut.isNotEmpty) {
      presences = presences
          .where((pr) => '${pr['statut']}' == _filterStatut)
          .toList();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Présences',
          subtitle: 'Suivi des présences et absences',
          onRefresh: () => p.loadPresences(),
        ),
        // Filters
        ProfWhiteCard(
          padding: const EdgeInsets.symmetric(
              horizontal: ProfUiSpacing.md, vertical: ProfUiSpacing.sm),
          child: Wrap(
            spacing: ProfUiSpacing.sm,
            runSpacing: ProfUiSpacing.xs,
            children: [
              DropdownButton<String>(
                value: _filterGroupe.isEmpty ? null : _filterGroupe,
                hint: const Text('Tous les groupes'),
                items: [
                  const DropdownMenuItem(value: '', child: Text('Tous les groupes')),
                  for (final g in groupes)
                    DropdownMenuItem(
                        value: '${g['id']}',
                        child: Text('${g['nom'] ?? '—'}')),
                ],
                onChanged: (v) =>
                    setState(() => _filterGroupe = v ?? ''),
                isDense: true,
                underline: const SizedBox(),
              ),
              const SizedBox(width: ProfUiSpacing.md),
              for (final s in ['', 'present', 'absent', 'en_retard'])
                ChoiceChip(
                  label: Text(_statusLabel(s)),
                  selected: _filterStatut == s,
                  selectedColor:
                      _statusColor(s).withValues(alpha: 0.15),
                  onSelected: (v) =>
                      setState(() => _filterStatut = v ? s : ''),
                ),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.sm),
        // Attendance summary
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _AttendanceSummaryCard(
                label: 'Total',
                count: p.presences.length,
                color: ProfUiColors.primary,
                icon: Icons.people_outline,
              ),
              _AttendanceSummaryCard(
                label: 'Présents',
                count: p.presences
                    .where((e) => e['statut'] == 'present')
                    .length,
                color: ProfUiColors.success,
                icon: Icons.check_circle_outline,
              ),
              _AttendanceSummaryCard(
                label: 'Absents',
                count: p.presences
                    .where((e) => e['statut'] == 'absent')
                    .length,
                color: ProfUiColors.error,
                icon: Icons.cancel_outlined,
              ),
              _AttendanceSummaryCard(
                label: 'En retard',
                count: p.presences
                    .where((e) => e['statut'] == 'en_retard')
                    .length,
                color: ProfUiColors.warning,
                icon: Icons.access_time_rounded,
              ),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.sm),
        // Table
        Expanded(
          child: presences.isEmpty
              ? Center(
                  child: Text(
                    'Aucune présence enregistrée',
                    style: TextStyle(color: c.textSecondary),
                  ),
                )
              : ProfWhiteCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(ProfUiRadius.lg),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: DataTable(
                        headingRowColor: WidgetStateProperty.all(
                            ProfUiColors.primary),
                        headingTextStyle: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                        dataRowMinHeight: 52,
                        columns: const [
                          DataColumn(label: Text('Étudiant')),
                          DataColumn(label: Text('Séance')),
                          DataColumn(label: Text('Groupe')),
                          DataColumn(label: Text('Date')),
                          DataColumn(label: Text('Statut')),
                          DataColumn(label: Text('Actions')),
                        ],
                        rows: [
                          for (final pr in presences)
                            DataRow(cells: [
                              DataCell(Text(
                                  '${pr['etudiant_prenom'] ?? ''} ${pr['etudiant_nom'] ?? ''}')),
                              DataCell(Text(
                                  '${pr['seance_titre'] ?? '—'}')),
                              DataCell(
                                  Text('${pr['groupe_nom'] ?? '—'}')),
                              DataCell(Text(
                                  '${pr['date'] ?? '—'}')),
                              DataCell(_StatusChip(
                                  statut: '${pr['statut'] ?? ''}')),
                              DataCell(
                                PopupMenuButton<String>(
                                  onSelected: (v) =>
                                      _changeStatut(pr, v, p),
                                  itemBuilder: (ctx) => [
                                    const PopupMenuItem(
                                        value: 'present',
                                        child: Text('Présent')),
                                    const PopupMenuItem(
                                        value: 'absent',
                                        child: Text('Absent')),
                                    const PopupMenuItem(
                                        value: 'en_retard',
                                        child: Text('En retard')),
                                  ],
                                  child: const Icon(Icons.edit_outlined,
                                      size: 18),
                                ),
                              ),
                            ]),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Future<void> _changeStatut(
      Map<String, dynamic> pr, String statut, ProfV2Provider p) async {
    await p.updatePresence(pr['id'], statut);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Présence mise à jour'),
      backgroundColor: ProfUiColors.success,
    ));
  }

  static String _statusLabel(String s) {
    switch (s) {
      case 'present':
        return 'Présent';
      case 'absent':
        return 'Absent';
      case 'en_retard':
        return 'En retard';
      default:
        return 'Tous';
    }
  }

  static Color _statusColor(String s) {
    switch (s) {
      case 'present':
        return ProfUiColors.success;
      case 'absent':
        return ProfUiColors.error;
      case 'en_retard':
        return ProfUiColors.warning;
      default:
        return ProfUiColors.primary;
    }
  }
}

class _AttendanceSummaryCard extends StatelessWidget {
  const _AttendanceSummaryCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      margin: const EdgeInsets.only(
          right: ProfUiSpacing.sm, bottom: ProfUiSpacing.sm),
      padding: const EdgeInsets.all(ProfUiSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(ProfUiRadius.md),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
              Text(label,
                  style: const TextStyle(
                      fontSize: 12,
                      color: ProfUiColors.textSecondary)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.statut});
  final String statut;

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    switch (statut) {
      case 'present':
        bg = ProfUiColors.success.withValues(alpha: 0.1);
        fg = ProfUiColors.success;
        label = 'Présent';
        break;
      case 'absent':
        bg = ProfUiColors.error.withValues(alpha: 0.1);
        fg = ProfUiColors.error;
        label = 'Absent';
        break;
      case 'en_retard':
        bg = ProfUiColors.warning.withValues(alpha: 0.1);
        fg = ProfUiColors.warning;
        label = 'En retard';
        break;
      default:
        bg = const Color(0xFFE5E7EB);
        fg = ProfUiColors.textSecondary;
        label = '—';
    }
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}
