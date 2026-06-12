import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/teacher/prof_v2/providers/prof_v2_provider.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_page_header.dart';
import 'package:profexcellent/features/teacher/prof_v2/widgets/prof_stat_card.dart';

class ExamsListScreen extends StatefulWidget {
  const ExamsListScreen({super.key});

  @override
  State<ExamsListScreen> createState() => _ExamsListScreenState();
}

class _ExamsListScreenState extends State<ExamsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfV2Provider>().loadExams();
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
          title: 'Examens',
          subtitle: '${p.exams.length} examen(s)',
          onRefresh: () => p.loadExams(),
          actions: [
            FilledButton.icon(
              onPressed: () => context.push('/prof/exams/new'),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Créer examen'),
            ),
          ],
        ),
        Expanded(
          child: p.loading && p.exams.isEmpty
              ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
              : p.exams.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_note_outlined,
                              size: 64,
                              color: ProfUiColors.primary
                                  .withValues(alpha: 0.3)),
                          const SizedBox(height: 16),
                          Text('Aucun examen créé',
                              style: TextStyle(
                                  color: c.textSecondary, fontSize: 16)),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () => context.push('/prof/exams/new'),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Créer un examen'),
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
                          itemCount: p.exams.length,
                          separatorBuilder: (_, __) =>
                              Divider(height: 1, color: c.borderColor),
                          itemBuilder: (ctx, i) {
                            final exam = p.exams[i];
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: ProfUiSpacing.md,
                                  vertical: ProfUiSpacing.xs),
                              leading: Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: ProfUiColors.primaryLight,
                                  borderRadius: BorderRadius.circular(
                                      ProfUiRadius.md),
                                ),
                                child: const Icon(Icons.edit_note_outlined,
                                    color: ProfUiColors.primary, size: 22),
                              ),
                              title: Text(
                                '${exam['titre'] ?? exam['title'] ?? 'Examen sans titre'}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15),
                              ),
                              subtitle: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  if (exam['matiere_nom'] != null)
                                    Text('${exam['matiere_nom']}',
                                        style: TextStyle(
                                            color: c.textSecondary,
                                            fontSize: 13)),
                                  Row(
                                    children: [
                                      Icon(Icons.calendar_today_outlined,
                                          size: 13,
                                          color: c.textSecondary),
                                      const SizedBox(width: 4),
                                      Text('${exam['date'] ?? '—'}',
                                          style: TextStyle(
                                              color: c.textSecondary,
                                              fontSize: 12)),
                                      const SizedBox(width: 12),
                                      Icon(Icons.timer_outlined,
                                          size: 13,
                                          color: c.textSecondary),
                                      const SizedBox(width: 4),
                                      Text(
                                          '${exam['duree'] ?? '—'} min',
                                          style: TextStyle(
                                              color: c.textSecondary,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ],
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: 'Saisir notes',
                                    icon: Icon(
                                        Icons.grading_outlined,
                                        color: ProfUiColors.secondary,
                                        size: 20),
                                    onPressed: () => context.push(
                                        '/prof/exams/${exam['id']}/notes'),
                                  ),
                                  IconButton(
                                    tooltip: 'Modifier',
                                    icon: const Icon(
                                        Icons.edit_outlined,
                                        color: Color(0xFFF59E0B),
                                        size: 20),
                                    onPressed: () => context.push(
                                        '/prof/exams/${exam['id']}/edit'),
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
}
