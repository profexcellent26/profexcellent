import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class MatieresScreen extends StatefulWidget {
  const MatieresScreen({super.key});

  @override
  State<MatieresScreen> createState() => _MatieresScreenState();
}

class _MatieresScreenState extends State<MatieresScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadMatieres();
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
          title: 'Matières',
          subtitle: '${p.matieres.length} matière(s) enseignée(s)',
          onRefresh: () => p.loadMatieres(),
          actions: [
            FilledButton.icon(
              onPressed: () => _showMatiereDialog(context, p, null),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Ajouter matière'),
            ),
          ],
        ),
        Expanded(
          child: p.loading && p.matieres.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : p.matieres.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.menu_book_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('Aucune matière ajoutée',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 16)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                _showMatiereDialog(context, p, null),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Ajouter une matière'),
                          ),
                        ],
                      ),
                    )
                  : ProfWhiteCard(
                      padding: EdgeInsets.zero,
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(ProfUiRadius.lg),
                        child: ListView.separated(
                          itemCount: p.matieres.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: c.borderColor),
                          itemBuilder: (ctx, i) {
                            final m = p.matieres[i];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: ProfUiSpacing.md,
                                  vertical: ProfUiSpacing.xs),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: ProfUiColors.primaryLight,
                                  borderRadius: BorderRadius.circular(
                                      ProfUiRadius.md),
                                ),
                                child: const Icon(Icons.menu_book_outlined,
                                    color: ProfUiColors.primary, size: 20),
                              ),
                              title: Text(
                                '${m['nom'] ?? m['name'] ?? '—'}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 15),
                              ),
                              subtitle: m['niveau'] != null
                                  ? Text(
                                      '${m['niveau']}',
                                      style: TextStyle(
                                          color: c.textSecondary,
                                          fontSize: 13),
                                    )
                                  : null,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Modifier',
                                    icon: const Icon(Icons.edit_outlined,
                                        size: 20,
                                        color: Color(0xFFF59E0B)),
                                    onPressed: () =>
                                        _showMatiereDialog(context, p, m),
                                  ),
                                  IconButton(
                                    tooltip: 'Supprimer',
                                    icon: Icon(Icons.delete_outlined,
                                        size: 20,
                                        color: ProfUiColors.error),
                                    onPressed: () =>
                                        _confirmDelete(context, p, m),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
        ),
      ],
    );
  }

  void _showMatiereDialog(
      BuildContext ctx, ProfV2Provider p, Map<String, dynamic>? m) {
    final nomCtrl = TextEditingController(
        text: m != null ? '${m['nom'] ?? m['name'] ?? ''}' : '');
    final niveauCtrl = TextEditingController(
        text: m != null ? '${m['niveau'] ?? ''}' : '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        title: Text(m == null ? 'Ajouter une matière' : 'Modifier la matière'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: nomCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nom de la matière *', isDense: true),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Requis' : null,
              ),
              const SizedBox(height: ProfUiSpacing.sm),
              TextFormField(
                controller: niveauCtrl,
                decoration: const InputDecoration(
                    labelText: 'Niveau scolaire', isDense: true),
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
                'niveau': niveauCtrl.text.trim(),
              };
              if (m == null) {
                await p.createMatiere(body);
              } else {
                await p.updateMatiere('${m['id']}', body);
              }
            },
            child: Text(m == null ? 'Ajouter' : 'Enregistrer'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(
      BuildContext ctx, ProfV2Provider p, Map<String, dynamic> m) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la matière ?'),
        content: const Text('Cette matière sera supprimée définitivement.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: ProfUiColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await p.deleteMatiere('${m['id']}');
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}
