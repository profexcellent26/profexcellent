import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

// Backward-compat alias
typedef MesEtudiantsScreen = EtudiantsListScreen;

class EtudiantsListScreen extends StatefulWidget {
  const EtudiantsListScreen({super.key});

  @override
  State<EtudiantsListScreen> createState() => _EtudiantsListScreenState();
}

class _EtudiantsListScreenState extends State<EtudiantsListScreen> {
  final _search = TextEditingController();
  String _query = '';
  String? _selectedGroupe;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadEtudiants();
      context.read<ProfV2Provider>().loadGroupes();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    final filtered = p.etudiants.where((e) {
      final name = '${e['prenom'] ?? ''} ${e['nom'] ?? ''}'.toLowerCase();
      final matchQuery =
          _query.isEmpty || name.contains(_query.toLowerCase());
      final matchGroupe = _selectedGroupe == null ||
          '${e['groupe_id']}' == _selectedGroupe;
      return matchQuery && matchGroupe;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Mes étudiants',
          subtitle: '${p.etudiants.length} étudiant(s) enregistré(s)',
          onRefresh: () => p.loadEtudiants(),
          actions: [
            FilledButton.icon(
              onPressed: () => context.push('/prof/etudiants/new'),
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        // Search + filter bar
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (v) => setState(() => _query = v),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un étudiant…',
                  prefixIcon: Icon(Icons.search),
                  isDense: true,
                ),
              ),
            ),
            const SizedBox(width: ProfUiSpacing.sm),
            if (p.groupes.isNotEmpty)
              DropdownButton<String?>(
                value: _selectedGroupe,
                hint: const Text('Tous les groupes'),
                items: [
                  const DropdownMenuItem(
                      value: null, child: Text('Tous les groupes')),
                  ...p.groupes.map((g) => DropdownMenuItem(
                        value: '${g['id']}',
                        child: Text('${g['nom'] ?? g['name'] ?? '—'}'),
                      )),
                ],
                onChanged: (v) => setState(() => _selectedGroupe = v),
                underline: const SizedBox(),
              ),
          ],
        ),
        const SizedBox(height: ProfUiSpacing.md),
        Expanded(
          child: p.loading && p.etudiants.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.school_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text(
                            p.etudiants.isEmpty
                                ? 'Aucun étudiant enregistré'
                                : 'Aucun résultat pour "$_query"',
                            style: TextStyle(
                                color: c.textSecondary, fontSize: 16),
                          ),
                          if (p.etudiants.isEmpty) ...[
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: () =>
                                  context.push('/prof/etudiants/new'),
                              icon: const Icon(Icons.person_add_outlined),
                              label: const Text('Ajouter un étudiant'),
                            ),
                          ],
                        ],
                      ),
                    )
                  : _EtudiantsList(
                      etudiants: filtered,
                      onEdit: (id) =>
                          context.push('/prof/etudiants/$id/edit'),
                      onDelete: (id) => _confirmDelete(context, p, id),
                      onView: (id) =>
                          context.push('/prof/etudiants/$id'),
                    ),
        ),
      ],
    );
  }

  void _confirmDelete(
      BuildContext ctx, ProfV2Provider p, String id) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer l\'étudiant ?'),
        content: const Text(
            'Cette action est irréversible. L\'étudiant sera supprimé définitivement.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: ProfUiColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteEtudiant(id);
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _EtudiantsList extends StatelessWidget {
  const _EtudiantsList({
    required this.etudiants,
    required this.onEdit,
    required this.onDelete,
    required this.onView,
  });
  final List<Map<String, dynamic>> etudiants;
  final void Function(String id) onEdit;
  final void Function(String id) onDelete;
  final void Function(String id) onView;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return ProfWhiteCard(
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ProfUiRadius.lg),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(ProfUiColors.primary),
            headingTextStyle: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            dataRowMinHeight: 52,
            columns: const [
              DataColumn(label: Text('#')),
              DataColumn(label: Text('Prénom')),
              DataColumn(label: Text('Nom')),
              DataColumn(label: Text('Email')),
              DataColumn(label: Text('Téléphone')),
              DataColumn(label: Text('Groupe')),
              DataColumn(label: Text('Actions')),
            ],
            rows: [
              for (var i = 0; i < etudiants.length; i++)
                DataRow(
                  color: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.hovered)) {
                      return c.tableRowHover;
                    }
                    return i.isOdd
                        ? const Color(0xFFF9FAFB)
                        : const Color(0xFFFFFFFF);
                  }),
                  cells: [
                    DataCell(Text(
                        '#${(i + 1).toString().padLeft(3, '0')}',
                        style: TextStyle(
                            color: c.textSecondary, fontSize: 12))),
                    DataCell(Text(
                        '${etudiants[i]['prenom'] ?? '—'}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600))),
                    DataCell(
                        Text('${etudiants[i]['nom'] ?? '—'}')),
                    DataCell(
                        Text('${etudiants[i]['email'] ?? '—'}')),
                    DataCell(
                        Text('${etudiants[i]['telephone'] ?? '—'}')),
                    DataCell(
                        Text('${etudiants[i]['groupe_nom'] ?? '—'}')),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Voir le profil',
                            icon: Icon(Icons.visibility_outlined,
                                color: ProfUiColors.primary, size: 20),
                            onPressed: () =>
                                onView('${etudiants[i]['id']}'),
                          ),
                          IconButton(
                            tooltip: 'Modifier',
                            icon: const Icon(Icons.edit_outlined,
                                color: Color(0xFFF59E0B), size: 20),
                            onPressed: () =>
                                onEdit('${etudiants[i]['id']}'),
                          ),
                          IconButton(
                            tooltip: 'Supprimer',
                            icon: Icon(Icons.delete_outlined,
                                color: ProfUiColors.error, size: 20),
                            onPressed: () =>
                                onDelete('${etudiants[i]['id']}'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
