import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

/// Teacher subjects management screen.
class TeacherSubjectsScreen extends StatefulWidget {
  const TeacherSubjectsScreen({super.key});

  @override
  State<TeacherSubjectsScreen> createState() =>
      _TeacherSubjectsScreenState();
}

class _TeacherSubjectsScreenState
    extends State<TeacherSubjectsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await context.read<TimetableProvider>().loadSubjects();
    });
  }

  void _openForm([SubjectModel? subject]) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SubjectFormSheet(subject: subject),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tp = context.watch<TimetableProvider>();
    final loading = tp.state == TimetableUiState.loading;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Matières'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Ajouter une matière',
            onPressed: () => _openForm(),
          ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(itemCount: 6)
          : tp.subjects.isEmpty
              ? ProfEmptyState(
                  icon: Icons.book_outlined,
                  title: 'Aucune matière',
                  subtitle:
                      'Ajoutez des matières pour les lier aux leçons.',
                  actionLabel: 'Ajouter',
                  onAction: () => _openForm(),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: tp.subjects.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (_, i) {
                    final s = tp.subjects[i];
                    final color = _hexColor(s.colorHex);
                    return ProfCard(
                      variant: ProfCardVariant.bordered,
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius:
                                BorderRadius.circular(AppRadius.medium),
                          ),
                          child: Icon(Icons.book_outlined, color: color),
                        ),
                        title: Text(
                          s.name,
                          style: const TextStyle(
                              fontWeight: FontWeight.w700),
                        ),
                        subtitle: s.code != null
                            ? Text('Code: ${s.code}',
                                style: const TextStyle(fontSize: 12))
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined,
                                  size: 20),
                              onPressed: () => _openForm(s),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20, color: AppColors.error),
                              onPressed: () =>
                                  _confirmDelete(context, s),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  void _confirmDelete(BuildContext ctx, SubjectModel s) {
    showDialog<void>(
      context: ctx,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer la matière ?'),
        content: Text('${s.name} sera supprimée définitivement.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Annuler')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await ctx.read<TimetableProvider>().deleteSubject(s.id);
              if (ctx.mounted) {
                ProfSnackbar.show(ctx,
                    variant: ProfSnackbarVariant.success,
                    message: 'Matière supprimée.');
              }
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

Color _hexColor(String hex) {
  final h = hex.replaceAll('#', '');
  return Color(int.parse('FF$h', radix: 16));
}

class _SubjectFormSheet extends StatefulWidget {
  const _SubjectFormSheet({this.subject});
  final SubjectModel? subject;

  @override
  State<_SubjectFormSheet> createState() => _SubjectFormSheetState();
}

class _SubjectFormSheetState extends State<_SubjectFormSheet> {
  final _form = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  Color _color = AppColors.primary;
  bool _saving = false;

  static const _palette = [
    AppColors.primary,
    AppColors.secondary,
    AppColors.success,
    AppColors.warning,
    AppColors.error,
    Color(0xFF8B5CF6),
    Color(0xFFEC4899),
    Color(0xFF14B8A6),
  ];

  @override
  void initState() {
    super.initState();
    final s = widget.subject;
    if (s != null) {
      _nameCtrl.text = s.name;
      _codeCtrl.text = s.code ?? '';
      _color = _hexColor(s.colorHex);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  String _colorToHex(Color c) {
    return '#${c.value.toRadixString(16).padLeft(8, '0').substring(2)}';
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final tp = context.read<TimetableProvider>();
    final auth = context.read<AuthProvider>().user;
    final model = SubjectModel(
      id: widget.subject?.id ?? '',
      schoolId: auth?.schoolId ?? '',
      name: _nameCtrl.text.trim(),
      code: _codeCtrl.text.trim().isEmpty ? null : _codeCtrl.text.trim(),
      colorHex: _colorToHex(_color),
    );
    try {
      if (widget.subject == null) {
        await tp.createSubject(model);
      } else {
        await tp.updateSubject(model.id, model);
      }
      if (mounted) {
        Navigator.of(context).pop();
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.success,
            message: 'Matière enregistrée.');
      }
    } catch (_) {
      if (mounted) {
        ProfSnackbar.show(context,
            variant: ProfSnackbarVariant.error,
            message: 'Erreur lors de l\'enregistrement.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.md,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              widget.subject == null
                  ? 'Nouvelle matière'
                  : 'Modifier la matière',
              style: AppTextStyles.forLocale(
                context,
                color: Theme.of(context).colorScheme.onSurface,
                size: 18,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Nom de la matière *',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.book_outlined),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Requis' : null,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _codeCtrl,
              decoration: const InputDecoration(
                labelText: 'Code (optionnel)',
                hintText: 'ex: MATH, FR, SVT',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.tag_outlined),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Couleur',
                style: AppTextStyles.forLocale(
                  context,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 13,
                  weight: FontWeight.w600,
                )),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: 8,
              children: _palette
                  .map((c) => GestureDetector(
                        onTap: () => setState(() => _color = c),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _color == c
                                  ? Colors.white
                                  : Colors.transparent,
                              width: 3,
                            ),
                            boxShadow: _color == c
                                ? [
                                    BoxShadow(
                                        color: c.withValues(alpha: 0.5),
                                        blurRadius: 6)
                                  ]
                                : null,
                          ),
                        ),
                      ))
                  .toList(),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52)),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : Text(widget.subject == null
                      ? 'Créer la matière'
                      : 'Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
