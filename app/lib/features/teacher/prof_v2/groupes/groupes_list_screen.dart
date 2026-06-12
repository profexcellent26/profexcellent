import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class GroupesListScreen extends StatefulWidget {
  const GroupesListScreen({super.key});

  @override
  State<GroupesListScreen> createState() => _GroupesListScreenState();
}

class _GroupesListScreenState extends State<GroupesListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadGroupes();
      context.read<ProfV2Provider>().loadEtudiants();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfV2Provider>();
    final c = ProfUiColors.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfPageHeader(
          title: 'Groupes',
          subtitle: '${p.groupes.length} groupe(s)',
          onRefresh: () => p.loadGroupes(),
          actions: [
            FilledButton.icon(
              onPressed: () => _showGroupeDialog(context, p, null),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Créer un groupe'),
            ),
          ],
        ),
        Expanded(
          child: p.loading && p.groupes.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.card)
              : p.groupes.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.groups_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('Aucun groupe créé',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 16)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                _showGroupeDialog(context, p, null),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Créer un groupe'),
                          ),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (ctx, constraints) {
                        final cols =
                            constraints.maxWidth > 900 ? 3 : (constraints.maxWidth > 600 ? 2 : 1);
                        return SingleChildScrollView(
                          child: Wrap(
                            spacing: ProfUiSpacing.md,
                            runSpacing: ProfUiSpacing.md,
                            children: [
                              for (final g in p.groupes)
                                SizedBox(
                                  width: (constraints.maxWidth -
                                          ProfUiSpacing.md * (cols - 1)) /
                                      cols,
                                  child: _GroupeCard(
                                    groupe: g,
                                    etudiantsCount: p.etudiants
                                        .where((e) =>
                                            '${e['groupe_id']}' ==
                                            '${g['id']}')
                                        .length,
                                    onEdit: () =>
                                        _showGroupeDialog(context, p, g),
                                    onDelete: () =>
                                        _confirmDelete(context, p, g),
                                    onViewStudents: () {
                                      context.go(
                                          '/prof/etudiants?groupe=${g['id']}');
                                    },
                                  ),
                                ),
                            ],
                          ),
                        );
                      },
                    ),
        ),
      ],
    );
  }

  void _showGroupeDialog(
      BuildContext ctx, ProfV2Provider p, Map<String, dynamic>? groupe) {
    final nomCtrl =
        TextEditingController(text: groupe != null ? '${groupe['nom'] ?? groupe['name'] ?? ''}' : '');
    final descCtrl = TextEditingController(
        text: groupe != null ? '${groupe['description'] ?? ''}' : '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: Text(groupe == null ? 'Créer un groupe' : 'Modifier le groupe'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nomCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nom du groupe *',
                  isDense: true,
                ),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: ProfUiSpacing.sm),
              TextFormField(
                controller: descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  isDense: true,
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: const Text('Annuler')),
          FilledButton(
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(dialogCtx);
              final body = {
                'nom': nomCtrl.text.trim(),
                'name': nomCtrl.text.trim(),
                'description': descCtrl.text.trim(),
              };
              if (groupe == null) {
                await p.createGroupe(body);
              } else {
                await p.updateGroupe('${groupe['id']}', body);
              }
            },
            child: Text(groupe == null ? 'Créer' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
      BuildContext ctx, ProfV2Provider p, Map<String, dynamic> g) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer le groupe ?'),
        content: const Text(
            'Les étudiants de ce groupe ne seront pas supprimés, uniquement le groupe.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: ProfUiColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteGroupe('${g['id']}');
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _GroupeCard extends StatelessWidget {
  const _GroupeCard({
    required this.groupe,
    required this.etudiantsCount,
    required this.onEdit,
    required this.onDelete,
    required this.onViewStudents,
  });
  final Map<String, dynamic> groupe;
  final int etudiantsCount;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onViewStudents;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final name = '${groupe['nom'] ?? groupe['name'] ?? '—'}';
    return ProfWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: ProfUiColors.secondary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(ProfUiRadius.md),
                ),
                child: const Icon(Icons.groups_outlined,
                    color: ProfUiColors.secondary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    if (groupe['description'] != null &&
                        '${groupe['description']}'.isNotEmpty)
                      Text('${groupe['description']}',
                          style: TextStyle(
                              fontSize: 13, color: c.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'edit') onEdit();
                  if (v == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'edit',
                      child: ListTile(
                          dense: true,
                          leading: Icon(Icons.edit_outlined, size: 18),
                          title: Text('Modifier'))),
                  const PopupMenuItem(
                      value: 'delete',
                      child: ListTile(
                          dense: true,
                          leading: Icon(Icons.delete_outlined,
                              size: 18, color: Color(0xFFEF4444)),
                          title: Text('Supprimer',
                              style:
                                  TextStyle(color: Color(0xFFEF4444))))),
                ],
              ),
            ],
          ),
          const SizedBox(height: ProfUiSpacing.md),
          Row(
            children: [
              Icon(Icons.school_outlined, size: 16, color: c.textSecondary),
              const SizedBox(width: 6),
              Text('$etudiantsCount étudiant(s)',
                  style:
                      TextStyle(fontSize: 13, color: c.textSecondary)),
              const Spacer(),
              TextButton(
                onPressed: onViewStudents,
                child: const Text('Voir les étudiants'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
