import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/admin/super_admin/lms/models/lms_exam_model.dart';
import 'package:profexcellent/features/admin/super_admin/lms/providers/lms_admin_provider.dart';

/// Liste des examens ou des quiz pour un cours.
class LmsAssessmentListScreen extends StatefulWidget {
  const LmsAssessmentListScreen({
    super.key,
    required this.courseId,
    required this.isQuiz,
  });

  final String courseId;
  final bool isQuiz;

  @override
  State<LmsAssessmentListScreen> createState() =>
      _LmsAssessmentListScreenState();
}

class _LmsAssessmentListScreenState extends State<LmsAssessmentListScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LmsAdminProvider>();
    final course = prov.courseById(widget.courseId);
    if (course == null) {
      return Scaffold(
        appBar: AppBar(title: Text('lms.exams.title'.tr())),
        body: Center(child: Text('lms.chapters.course_not_found'.tr())),
      );
    }

    final rows = widget.isQuiz
        ? prov.quizzesFiltered(widget.courseId, _search.text)
        : prov.examsFiltered(widget.courseId, _search.text);

    final base = '/admin/lms/courses/${widget.courseId}';
    final segment = widget.isQuiz ? 'quizzes' : 'exams';
    final selectPath =
        widget.isQuiz ? '/admin/lms/quizzes' : '/admin/lms/exams';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isQuiz
              ? 'lms.quizzes.for_course_title'
                  .tr(namedArgs: {'course': course.title})
              : 'lms.exams.for_course_title'
                  .tr(namedArgs: {'course': course.title}),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(selectPath),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh, size: 18),
            label: Text('lms.categories.refresh'.tr()),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Text(
            widget.isQuiz
                ? 'Dashboard › ${'lms.quizzes.breadcrumb_list'.tr()}'
                : 'Dashboard › ${'lms.exams.breadcrumb_list'.tr()}',
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              FilledButton.icon(
                onPressed: () => context.push('$base/$segment/new'),
                icon: const Icon(Icons.add, size: 18),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                label: Text(
                  widget.isQuiz
                      ? 'lms.quizzes.new'.tr()
                      : 'lms.exams.new'.tr(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: widget.isQuiz
                        ? 'lms.quizzes.search_hint'.tr()
                        : 'lms.exams.search_hint'.tr(),
                    isDense: true,
                    suffixIcon: Container(
                      margin: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.search, color: Colors.white),
                        onPressed: () => setState(() {}),
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (rows.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  widget.isQuiz
                      ? 'lms.quizzes.none'.tr()
                      : 'lms.exams.none'.tr(),
                  style: TextStyle(color: AppColors.error, fontSize: 14),
                ),
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(
                  AppColors.primary.withValues(alpha: 0.95),
                ),
                headingTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
                columns: [
                  DataColumn(label: Text('lms.exams.col_number'.tr())),
                  DataColumn(label: Text('lms.exams.col_title'.tr())),
                  DataColumn(label: Text('lms.exams.col_questions'.tr())),
                  DataColumn(label: Text('lms.exams.col_duration'.tr())),
                  DataColumn(label: Text('lms.exams.col_mark_per_q'.tr())),
                  DataColumn(label: Text('lms.exams.col_pass'.tr())),
                  DataColumn(label: Text('lms.chapters.col_action'.tr())),
                ],
                rows: [
                  for (final LmsExamModel e in rows)
                    DataRow(
                      cells: [
                        DataCell(Text(e.id)),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(
                              e.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(Text('${e.totalQuestions}')),
                        DataCell(
                          Text(
                            'lms.exams.duration_minutes'.tr(
                              namedArgs: {'n': '${e.durationMinutes}'},
                            ),
                          ),
                        ),
                        DataCell(Text('${e.markPerQuestion}')),
                        DataCell(Text('${e.passMarks}')),
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: Colors.orange,
                                  size: 20,
                                ),
                                onPressed: () => context.push(
                                  '$base/$segment/${e.id}/edit',
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  final ok = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text('app.confirm'.tr()),
                                      content: Text(
                                        widget.isQuiz
                                            ? 'lms.quizzes.delete_confirm'.tr()
                                            : 'lms.exams.delete_confirm'.tr(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, false),
                                          child: Text('app.cancel'.tr()),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(ctx, true),
                                          child: Text('app.delete'.tr()),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (ok == true && context.mounted) {
                                    if (widget.isQuiz) {
                                      prov.deleteQuiz(widget.courseId, e.id);
                                    } else {
                                      prov.deleteExam(widget.courseId, e.id);
                                    }
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
