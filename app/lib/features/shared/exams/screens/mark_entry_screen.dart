import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_avatar.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_result_model.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';

class MarkEntryScreen extends StatefulWidget {
  const MarkEntryScreen({
    super.key,
    required this.examId,
  });

  final String examId;

  @override
  State<MarkEntryScreen> createState() => _MarkEntryScreenState();
}

class _MarkEntryScreenState extends State<MarkEntryScreen> {
  ExamModel? _exam;
  final Map<String, TextEditingController> _scoreCtrls = {};
  final Map<String, TextEditingController> _commentCtrls = {};
  final Map<String, bool> _absent = {};

  @override
  void dispose() {
    for (final c in _scoreCtrls.values) {
      c.dispose();
    }
    for (final c in _commentCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final ep = context.read<ExamProvider>();
    await ep.loadGradeScales();
    await ep.loadExamResults(widget.examId);
    var draft = await ep.loadMarksDraft(widget.examId);
    if (draft.isEmpty && ep.results.isNotEmpty) {
      draft = [
        for (final r in ep.results)
          {
            'student_id': r.studentId,
            'score': r.score,
            'comment': r.comment,
            'is_absent': r.isAbsent,
          },
      ];
    }
    _hydrateFromDraft(ep.results, draft);
    if (mounted) setState(() {});
  }

  void _hydrateFromDraft(
    List<ExamResultModel> results,
    List<Map<String, dynamic>> draft,
  ) {
    for (final c in _scoreCtrls.values) {
      c.dispose();
    }
    for (final c in _commentCtrls.values) {
      c.dispose();
    }
    _scoreCtrls.clear();
    _commentCtrls.clear();
    _absent.clear();

    final byId = {for (final d in draft) '${d['student_id']}': d};

    for (final r in results) {
      final d = byId[r.studentId];
      final score = d != null ? d['score'] : r.score;
      final comment = (d != null ? d['comment'] : r.comment)?.toString() ?? '';
      final abs = d != null
          ? (d['is_absent'] == true || d['is_absent'] == 1)
          : r.isAbsent;
      _scoreCtrls[r.studentId] = TextEditingController(
        text: score != null ? '$score' : '',
      );
      _commentCtrls[r.studentId] = TextEditingController(text: comment);
      _absent[r.studentId] = abs;
    }
  }

  double get _passThreshold {
    final ep = context.read<ExamProvider>();
    if (ep.scales.isEmpty) return 10;
    return ep.scales.first.passThreshold;
  }

  Future<void> _saveDraft() async {
    final ep = context.read<ExamProvider>();
    final rows = _buildRows();
    await ep.saveMarksDraft(widget.examId, rows);
    if (mounted) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'exams.draft_saved'.tr(),
      );
    }
  }

  List<Map<String, dynamic>> _buildRows() {
    final ep = context.read<ExamProvider>();
    return [
      for (final r in ep.results)
        {
          'student_id': r.studentId,
          'score': double.tryParse(_scoreCtrls[r.studentId]?.text ?? ''),
          'comment': _commentCtrls[r.studentId]?.text,
          'is_absent': _absent[r.studentId] ?? false,
        },
    ];
  }

  Future<void> _submit() async {
    final ep = context.read<ExamProvider>();
    final rows = _buildRows();
    await ep.bulkSaveResults(widget.examId, rows);
    if (mounted && ep.errorKey != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: ep.errorKey!.tr(),
      );
    } else if (mounted) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'app.save'.tr(),
      );
    }
  }

  Future<void> _publish() async {
    final ep = context.read<ExamProvider>();
    final count = ep.results.length;
    final ok = await ProfDialog.show<bool>(
      context,
      variant: ProfDialogVariant.confirm,
      title: 'exams.marks.publish.confirm'.tr(),
      message: 'exams.marks.publish.notify_count'.tr(
        namedArgs: {'count': '$count'},
      ),
      confirmLabel: 'exams.marks.publish.label'.tr(),
      cancelLabel: 'app.cancel'.tr(),
    );
    if (ok != true) return;
    await _submit();
    await ep.publishResults(widget.examId);
    if (mounted && ep.errorKey != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: ep.errorKey!.tr(),
      );
    }
  }

  Color _scoreColor(double? score, bool absent) {
    if (absent) return AppColors.outlineDark;
    if (score == null) return Theme.of(context).colorScheme.onSurface;
    return score >= _passThreshold ? AppColors.success : AppColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<ExamProvider>();
    final scheme = Theme.of(context).colorScheme;
    final max = _exam?.maxScore ?? 20;

    return Scaffold(
      appBar: AppBar(title: Text('exams.marks.title'.tr())),
      body: ep.state == ExamUiState.loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : ep.results.isEmpty
              ? ProfEmptyState(
                  icon: Icons.school_outlined,
                  title: 'app.empty.title'.tr(),
                  subtitle: 'app.empty.subtitle'.tr(),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'exams.marks.progress'.tr(namedArgs: {
                              'done': '${ep.results.where((r) {
                                final s = _scoreCtrls[r.studentId]?.text ?? '';
                                return s.isNotEmpty || (_absent[r.studentId] ?? false);
                              }).length}',
                              'total': '${ep.results.length}',
                            }),
                            style: AppTextStyles.forLocale(
                              context,
                              color: scheme.onSurface,
                              size: 14,
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            '${'exams.form.max_score'.tr()}: $max',
                            style: AppTextStyles.forLocale(
                              context,
                              color: scheme.onSurface.withValues(alpha: 0.65),
                              size: 13,
                              weight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                        ),
                        itemCount: ep.results.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (context, i) {
                          final r = ep.results[i];
                          final abs = _absent[r.studentId] ?? false;
                          final initials =
                              '${r.firstName.isNotEmpty ? r.firstName[0] : ''}'
                              '${r.lastName.isNotEmpty ? r.lastName[0] : ''}';
                          final score = double.tryParse(
                            _scoreCtrls[r.studentId]?.text ?? '',
                          );
                          return AnimatedContainer(
                            duration: AppDurations.fast,
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius:
                                  BorderRadius.circular(AppRadius.medium),
                              border: Border.all(
                                color: _scoreColor(score, abs)
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: ExpansionTile(
                              leading: ProfAvatar(
                                imageUrl: r.photoUrl,
                                initials: initials.toUpperCase(),
                                size: ProfAvatarSize.small,
                              ),
                              title: Text(
                                r.fullName,
                                style: AppTextStyles.forLocale(
                                  context,
                                  color: scheme.onSurface,
                                  size: 15,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Switch(
                                    value: abs,
                                    onChanged: (v) {
                                      setState(() => _absent[r.studentId] = v);
                                    },
                                  ),
                                  Text(
                                    'exams.marks.absent'.tr(),
                                    style: AppTextStyles.forLocale(
                                      context,
                                      color: scheme.onSurface,
                                      size: 12,
                                      weight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(AppSpacing.md),
                                  child: Column(
                                    children: [
                                      ProfTextField(
                                        label: 'gradebook.average'.tr(),
                                        controller: _scoreCtrls[r.studentId],
                                        enabled: !abs,
                                        keyboardType: TextInputType.number,
                                        onChanged: (_) => setState(() {}),
                                      ),
                                      ProfTextField(
                                        label: 'exams.marks.comment'.tr(),
                                        controller: _commentCtrls[r.studentId],
                                        variant: ProfTextFieldVariant.multiline,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        children: [
                          ProfButton(
                            label: 'exams.marks.save_draft'.tr(),
                            variant: ProfButtonVariant.secondary,
                            onPressed: _saveDraft,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ProfButton(
                            label: 'app.save'.tr(),
                            onPressed: _submit,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          ProfButton(
                            label: 'exams.marks.publish.label'.tr(),
                            onPressed: _publish,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }
}
