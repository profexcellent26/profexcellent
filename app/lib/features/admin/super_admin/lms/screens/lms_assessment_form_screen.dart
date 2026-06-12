import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_question_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

class _DraftQuestion {
  _DraftQuestion.mcq()
      : kind = LmsQuestionKind.multipleChoice,
        options = List.generate(4, (_) => TextEditingController()),
        stableId = '';

  _DraftQuestion.tf()
      : kind = LmsQuestionKind.trueFalse,
        options = <TextEditingController>[],
        stableId = '';

  final LmsQuestionKind kind;
  String stableId;
  final TextEditingController prompt = TextEditingController();
  final List<TextEditingController> options;
  final List<bool> mcqCorrect = [false, false, false, false];
  bool tfCorrectIsTrue = true;

  void dispose() {
    prompt.dispose();
    for (final c in options) {
      c.dispose();
    }
  }

  static _DraftQuestion fromModel(LmsExamQuestionModel q) {
    if (q.kind == LmsQuestionKind.trueFalse) {
      final d = _DraftQuestion.tf();
      d.stableId = q.id;
      d.prompt.text = q.prompt;
      d.tfCorrectIsTrue = q.correctIndices.contains(0);
      return d;
    }
    final d = _DraftQuestion.mcq();
    d.stableId = q.id;
    d.prompt.text = q.prompt;
    for (var i = 0; i < 4; i++) {
      d.options[i].text = i < q.options.length ? q.options[i] : '';
      d.mcqCorrect[i] = q.correctIndices.contains(i);
    }
    return d;
  }

  LmsExamQuestionModel? toModel() {
    final p = prompt.text.trim();
    if (p.isEmpty) return null;
    if (kind == LmsQuestionKind.trueFalse) {
      return LmsExamQuestionModel(
        id: stableId,
        kind: kind,
        prompt: p,
        options: LmsExamQuestionModel.defaultTfOptions(),
        correctIndices: tfCorrectIsTrue ? {0} : {1},
      );
    }
    final texts = options.map((c) => c.text.trim()).toList();
    if (texts.any((t) => t.isEmpty)) return null;
    final correct = <int>{};
    for (var i = 0; i < 4; i++) {
      if (mcqCorrect[i]) correct.add(i);
    }
    if (correct.isEmpty) return null;
    return LmsExamQuestionModel(
      id: stableId,
      kind: kind,
      prompt: p,
      options: texts,
      correctIndices: correct,
    );
  }
}

/// Création / édition d’un examen ou d’un quiz (QCM & Vrai/Faux).
class LmsAssessmentFormScreen extends StatefulWidget {
  const LmsAssessmentFormScreen({
    super.key,
    required this.courseId,
    required this.isQuiz,
    this.assessmentId,
  });

  final String courseId;
  final bool isQuiz;
  final String? assessmentId;

  @override
  State<LmsAssessmentFormScreen> createState() =>
      _LmsAssessmentFormScreenState();
}

class _LmsAssessmentFormScreenState extends State<LmsAssessmentFormScreen> {
  final _title = TextEditingController();
  final _duration = TextEditingController();
  final _markPerQ = TextEditingController();
  final _passMarks = TextEditingController();
  final List<_DraftQuestion> _drafts = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    final prov = context.read<LmsAdminProvider>();
    final existing = widget.assessmentId == null
        ? null
        : (widget.isQuiz
            ? prov.quizById(widget.courseId, widget.assessmentId!)
            : prov.examById(widget.courseId, widget.assessmentId!));
    for (final d in _drafts) {
      d.dispose();
    }
    _drafts.clear();
    if (existing != null) {
      _title.text = existing.title;
      _duration.text = '${existing.durationMinutes}';
      _markPerQ.text = '${existing.markPerQuestion}';
      _passMarks.text = '${existing.passMarks}';
      for (final q in existing.questions) {
        _drafts.add(_DraftQuestion.fromModel(q));
      }
    } else {
      _duration.text = '30';
      _markPerQ.text = '1';
      _passMarks.text = '5';
    }
    setState(() {});
  }

  @override
  void dispose() {
    _title.dispose();
    _duration.dispose();
    _markPerQ.dispose();
    _passMarks.dispose();
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  void _removeDraft(int i) {
    setState(() {
      _drafts[i].dispose();
      _drafts.removeAt(i);
    });
  }

  void _submit() {
    final prov = context.read<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    if (course == null) return;

    final duration = int.tryParse(_duration.text.trim()) ?? 0;
    final mpq = double.tryParse(_markPerQ.text.trim().replaceAll(',', '.')) ?? 0;
    final pass = double.tryParse(_passMarks.text.trim().replaceAll(',', '.')) ?? 0;
    final title = _title.text.trim();
    if (title.isEmpty || duration <= 0 || mpq <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('lms.exams.form.validation'.tr())),
      );
      return;
    }

    final built = <LmsExamQuestionModel>[];
    for (final d in _drafts) {
      final m = d.toModel();
      if (m == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('lms.exams.form.question_invalid'.tr())),
        );
        return;
      }
      built.add(m);
    }
    if (built.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('lms.exams.form.need_question'.tr())),
      );
      return;
    }

    final maxScore = built.length * mpq;
    if (pass > maxScore) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('lms.exams.form.pass_too_high'.tr())),
      );
      return;
    }

    final model = LmsExamModel(
      id: widget.assessmentId ?? '',
      courseId: widget.courseId,
      title: title,
      durationMinutes: duration,
      markPerQuestion: mpq,
      passMarks: pass,
      questions: built,
    );

    if (widget.assessmentId != null) {
      if (widget.isQuiz) {
        prov.updateQuiz(widget.courseId, widget.assessmentId!, model);
      } else {
        prov.updateExam(widget.courseId, widget.assessmentId!, model);
      }
    } else {
      if (widget.isQuiz) {
        prov.addQuiz(model);
      } else {
        prov.addExam(model);
      }
    }

    if (mounted) {
      final seg = widget.isQuiz ? 'quizzes' : 'exams';
      context.go(
        '/admin/lms/courses/${widget.courseId}/$seg',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    final isEdit = widget.assessmentId != null;
    final base = '/admin/lms/courses/${widget.courseId}';
    final seg = widget.isQuiz ? 'quizzes' : 'exams';

    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: Text('lms.exams.title'.tr())),
        body: Center(child: Text('lms.chapters.course_not_found'.tr())),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? (widget.isQuiz
                  ? 'lms.quizzes.form.edit_title'.tr()
                  : 'lms.exams.form.edit_title'.tr())
              : (widget.isQuiz
                  ? 'lms.quizzes.form.new_title'.tr()
                  : 'lms.exams.form.new_title'.tr()),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('$base/$seg'),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _load()),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('lms.categories.refresh'.tr()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            isEdit
                ? (widget.isQuiz
                    ? 'Dashboard › ${'lms.quizzes.form.breadcrumb_edit'.tr()}'
                    : 'Dashboard › ${'lms.exams.form.breadcrumb_edit'.tr()}')
                : (widget.isQuiz
                    ? 'Dashboard › ${'lms.quizzes.form.breadcrumb_new'.tr()}'
                    : 'Dashboard › ${'lms.exams.form.breadcrumb_new'.tr()}'),
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${'lms.exams.form.course'.tr()}: ${course.title}',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _title,
            decoration: InputDecoration(
              labelText: 'lms.exams.form.exam_title'.tr(),
              hintText: 'lms.exams.form.exam_title_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _duration,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'lms.exams.form.duration'.tr(),
              hintText: 'lms.exams.form.duration_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _markPerQ,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'lms.exams.form.mark_per_question'.tr(),
              hintText: 'lms.exams.form.mark_per_question_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _passMarks,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'lms.exams.form.pass_marks'.tr(),
              hintText: 'lms.exams.form.pass_marks_hint'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Text(
                'lms.exams.form.questions_header'.tr(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () => setState(() => _drafts.add(_DraftQuestion.mcq())),
                icon: const Icon(Icons.add, size: 18),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.primary),
                ),
                label: Text('lms.exams.form.add_mcq'.tr()),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: () => setState(() => _drafts.add(_DraftQuestion.tf())),
                icon: const Icon(Icons.add, size: 18),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                label: Text('lms.exams.form.add_tf'.tr()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < _drafts.length; i++) ...[
            _QuestionCard(
              index: i,
              draft: _drafts[i],
              onRemove: () => _removeDraft(i),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
            ),
            child: Text(
              isEdit
                  ? 'lms.exams.form.save'.tr()
                  : 'lms.exams.form.create'.tr(),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestionCard extends StatefulWidget {
  const _QuestionCard({
    required this.index,
    required this.draft,
    required this.onRemove,
  });

  final int index;
  final _DraftQuestion draft;
  final VoidCallback onRemove;

  @override
  State<_QuestionCard> createState() => _QuestionCardState();
}

class _QuestionCardState extends State<_QuestionCard> {
  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  '${'lms.exams.form.question_label'.tr()} ${widget.index + 1}'
                  ' (${draft.kind == LmsQuestionKind.multipleChoice ? 'QCM' : 'V/F'})',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: widget.onRemove,
                ),
              ],
            ),
            TextField(
              controller: draft.prompt,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'lms.exams.form.question_text'.tr(),
                hintText: 'lms.exams.form.question_text_hint'.tr(),
                border: const OutlineInputBorder(),
              ),
            ),
            if (draft.kind == LmsQuestionKind.multipleChoice) ...[
              const SizedBox(height: AppSpacing.md),
              ...List.generate(4, (j) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text(
                          '${String.fromCharCode(65 + j)}.',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: draft.options[j],
                          decoration: InputDecoration(
                            hintText: 'lms.exams.form.option_hint'.tr(),
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      Checkbox(
                        value: draft.mcqCorrect[j],
                        onChanged: (v) => setState(
                          () => draft.mcqCorrect[j] = v ?? false,
                        ),
                      ),
                      Text(
                        'lms.exams.form.correct'.tr(),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                );
              }),
            ] else ...[
              const SizedBox(height: AppSpacing.sm),
              Align(
                alignment: Alignment.centerLeft,
                child: SegmentedButton<bool>(
                  segments: [
                    ButtonSegment<bool>(
                      value: true,
                      label: Text('lms.exams.form.tf_true'.tr()),
                    ),
                    ButtonSegment<bool>(
                      value: false,
                      label: Text('lms.exams.form.tf_false'.tr()),
                    ),
                  ],
                  selected: {draft.tfCorrectIsTrue},
                  onSelectionChanged: (s) => setState(() {
                    if (s.isNotEmpty) draft.tfCorrectIsTrue = s.first;
                  }),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
