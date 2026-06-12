import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/timetable/data/models/subject_model.dart';
import 'package:profexcellent/features/shared/timetable/providers/timetable_provider.dart';

const _kPalette = [
  '#4F46E5',
  '#06B6D4',
  '#10B981',
  '#F59E0B',
  '#EF4444',
  '#8B5CF6',
  '#EC4899',
  '#14B8A6',
  '#F97316',
  '#64748B',
];

class SubjectManagementScreen extends StatefulWidget {
  const SubjectManagementScreen({super.key});

  @override
  State<SubjectManagementScreen> createState() =>
      _SubjectManagementScreenState();
}

class _SubjectManagementScreenState extends State<SubjectManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => context.read<TimetableProvider>().loadSubjects());
  }

  Future<void> _edit([SubjectModel? existing]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final code = TextEditingController(text: existing?.code ?? '');
    final desc = TextEditingController(text: existing?.description ?? '');
    var color = existing?.colorHex ?? _kPalette.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          existing == null ? 'subjects.add'.tr() : 'app.edit'.tr(),
        ),
        content: StatefulBuilder(
          builder: (ctx, setSt) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProfTextField(controller: name, label: 'subjects.name'.tr()),
                ProfTextField(controller: code, label: 'subjects.code'.tr()),
                ProfTextField(
                  controller: desc,
                  label: 'subjects.description'.tr(),
                  variant: ProfTextFieldVariant.multiline,
                  maxLines: 2,
                ),
                Text('subjects.color'.tr()),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: _kPalette
                      .map(
                        (h) => GestureDetector(
                          onTap: () => setSt(() => color = h),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: Color(int.parse(h.replaceFirst('#', '0xFF'))),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: color == h
                                    ? AppColors.primary
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('app.cancel'.tr()),
          ),
          ProfButton(
            label: 'app.save'.tr(),
            onPressed: () async {
              final model = SubjectModel(
                id: existing?.id ?? '',
                schoolId: existing?.schoolId ?? '',
                name: name.text.trim(),
                code: code.text.trim().isEmpty ? null : code.text.trim(),
                colorHex: color,
                description:
                    desc.text.trim().isEmpty ? null : desc.text.trim(),
              );
              final p = context.read<TimetableProvider>();
              if (existing == null) {
                await p.createSubject(model);
              } else {
                await p.updateSubject(existing.id, model);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<TimetableProvider>();

    return Scaffold(
      appBar: AppBar(title: Text('subjects.title'.tr())),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _edit(null),
        child: const Icon(Icons.add),
      ),
      body: p.state == TimetableUiState.loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : p.subjects.isEmpty
              ? ProfEmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'subjects.empty'.tr(),
                  subtitle: 'app.empty.subtitle'.tr(),
                  actionLabel: 'subjects.add'.tr(),
                  onAction: () => _edit(null),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  itemCount: p.subjects.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, i) {
                    final s = p.subjects[i];
                    final c = Color(
                      int.tryParse(s.colorHex.replaceFirst('#', '0xFF')) ??
                          0xFF4F46E5,
                    );
                    return ProfCard(
                      onTap: () => _edit(s),
                      child: ListTile(
                        leading: Container(
                          width: 4,
                          height: 40,
                          decoration: BoxDecoration(
                            color: c,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        title: Text(s.name),
                        subtitle: Text(s.code ?? ''),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await ProfDialog.show<bool>(
                              context,
                              variant: ProfDialogVariant.confirm,
                              title: 'app.delete'.tr(),
                              message: 'app.confirm'.tr(),
                              confirmLabel: 'app.delete'.tr(),
                              cancelLabel: 'app.cancel'.tr(),
                            );
                            if (ok == true) {
                              await p.deleteSubject(s.id);
                            }
                          },
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
