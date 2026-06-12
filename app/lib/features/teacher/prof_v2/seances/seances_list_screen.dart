import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

// Backward-compat alias
typedef MesSeancesProfScreen = SeancesListScreen;

class SeancesListScreen extends StatefulWidget {
  const SeancesListScreen({super.key});

  @override
  State<SeancesListScreen> createState() => _SeancesListScreenState();
}

class _SeancesListScreenState extends State<SeancesListScreen> {
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadSeances();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    final filtered = _filter == 'all'
        ? p.seances
        : p.seances.where((s) => s['statut'] == _filter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Mes séances',
          subtitle: '${p.seances.length} séance(s) au total',
          onRefresh: () => p.loadSeances(),
          actions: [
            FilledButton.icon(
              onPressed: () => context.push('/prof/seances/new'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Planifier'),
            ),
          ],
        ),
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _FilterChip(
                label: 'Toutes',
                selected: _filter == 'all',
                onTap: () => setState(() => _filter = 'all'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Programmées',
                selected: _filter == 'programmee',
                color: const Color(0xFF1D4ED8),
                onTap: () => setState(() => _filter = 'programmee'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Effectuées',
                selected: _filter == 'effectuee',
                color: const Color(0xFF065F46),
                onTap: () => setState(() => _filter = 'effectuee'),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: 'Annulées',
                selected: _filter == 'annulee',
                color: const Color(0xFF991B1B),
                onTap: () => setState(() => _filter = 'annulee'),
              ),
            ],
          ),
        ),
        const SizedBox(height: ProfUiSpacing.md),
        Expanded(
          child: p.loading && p.seances.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.event_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('Aucune séance trouvée',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 16)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                context.push('/prof/seances/new'),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Planifier une séance'),
                          ),
                        ],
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
                              DataColumn(label: Text('Matière')),
                              DataColumn(label: Text('Groupe')),
                              DataColumn(label: Text('Date')),
                              DataColumn(label: Text('Heure')),
                              DataColumn(label: Text('Statut')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: [
                              for (final s in filtered)
                                DataRow(cells: [
                                  DataCell(Text(
                                      '${s['matiere_nom'] ?? '—'}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600))),
                                  DataCell(Text(
                                      '${s['groupe_nom'] ?? '—'}')),
                                  DataCell(
                                      Text('${s['date'] ?? '—'}')),
                                  DataCell(Text(
                                      '${s['heure_debut'] ?? '—'} – ${s['heure_fin'] ?? '—'}')),
                                  DataCell(_SeanceStatusBadge(
                                      status: '${s['statut'] ?? ''}')),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (s['statut'] == 'programmee')
                                          IconButton(
                                            tooltip: 'Marquer présences',
                                            icon: Icon(
                                                Icons.fact_check_outlined,
                                                color:
                                                    ProfUiColors.secondary,
                                                size: 20),
                                            onPressed: () =>
                                                context.push(
                                                    '/prof/presences?seance=${s['id']}'),
                                          ),
                                        IconButton(
                                          tooltip: 'Modifier',
                                          icon: const Icon(
                                              Icons.edit_outlined,
                                              color: Color(0xFFF59E0B),
                                              size: 20),
                                          onPressed: () =>
                                              context.push(
                                                  '/prof/seances/${s['id']}/edit'),
                                        ),
                                        IconButton(
                                          tooltip: 'Supprimer',
                                          icon: Icon(
                                              Icons.delete_outlined,
                                              color: ProfUiColors.error,
                                              size: 20),
                                          onPressed: () =>
                                              _confirmDelete(
                                                  context, p, s),
                                        ),
                                      ],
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

  void _confirmDelete(
      BuildContext ctx, ProfV2Provider p, Map<String, dynamic> s) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la séance ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ProfUiColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteSeance('${s['id']}');
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? ProfUiColors.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? activeColor : ProfUiColors.bgCard,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
              color:
                  selected ? activeColor : ProfUiColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected
                ? const Color(0xFFFFFFFF)
                : ProfUiColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SeanceStatusBadge extends StatelessWidget {
  const _SeanceStatusBadge({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    Color bg, text;
    String label;
    switch (status) {
      case 'programmee':
        bg = const Color(0xFFDBEAFE);
        text = const Color(0xFF1D4ED8);
        label = 'Programmée';
        break;
      case 'effectuee':
        bg = const Color(0xFFD1FAE5);
        text = const Color(0xFF065F46);
        label = 'Effectuée';
        break;
      case 'annulee':
        bg = const Color(0xFFFEE2E2);
        text = const Color(0xFF991B1B);
        label = 'Annulée';
        break;
      default:
        bg = const Color(0xFFF3F4F6);
        text = const Color(0xFF374151);
        label = status.isEmpty ? '—' : status;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12, fontWeight: FontWeight.w600, color: text)),
    );
  }
}
