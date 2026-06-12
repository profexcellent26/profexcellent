import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_button.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/shared/exams/data/models/academic_period_model.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';
import 'package:profexcellent/features/shared/exams/providers/exam_provider.dart';

class ExamsListScreen extends StatefulWidget {
  const ExamsListScreen({
    super.key,
    this.isSchoolAdmin = false,
  });

  final bool isSchoolAdmin;

  @override
  State<ExamsListScreen> createState() => _ExamsListScreenState();
}

class _ExamsListScreenState extends State<ExamsListScreen> {
  AcademicPeriodModel? _period;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final ep = context.read<ExamProvider>();
      await ep.loadPeriods();
      if (ep.periods.isNotEmpty) {
        _period = ep.periods.firstWhere(
          (p) => p.isActive,
          orElse: () => ep.periods.first,
        );
      }
      await _reload();
    });
  }

  Future<void> _reload() async {
    final ep = context.read<ExamProvider>();
    final st = _filter == 'all'
        ? null
        : _filter == 'scheduled'
            ? 'scheduled'
            : _filter == 'completed'
                ? 'completed'
                : null;
    await ep.loadExams(
      periodId: _period?.id,
      status: st,
    );
    final auth = context.read<AuthProvider>().user;
    if (auth?.schoolId != null) {
      await ep.loadUpcomingExams(auth!.schoolId!);
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ep = context.watch<ExamProvider>();
    final base = widget.isSchoolAdmin ? '/school-admin/exams' : '/teacher/exams';

    return Scaffold(
      appBar: AppBar(
        title: Text('exams.title'.tr()),
        actions: [
          if (ep.upcoming.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: ProfCard(
                  variant: ProfCardVariant.bordered,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    '${ep.upcoming.length}',
                    style: AppTextStyles.forLocale(
                      context,
                      color: AppColors.primary,
                      size: 12,
                      weight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('$base/new'),
        icon: const Icon(Icons.add),
        label: Text('exams.schedule'.tr()),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ep.periods.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                itemCount: ep.periods.length,
                itemBuilder: (context, i) {
                  final p = ep.periods[i];
                  final sel = _period?.id == p.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(p.name),
                      selected: sel,
                      onSelected: (_) {
                        setState(() => _period = p);
                        _reload();
                      },
                    ),
                  );
                },
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Wrap(
              spacing: AppSpacing.xs,
              children: [
                _FilterChip(
                  id: 'all',
                  label: 'app.all'.tr(),
                  selected: _filter,
                  onSelect: (v) => setState(() => _filter = v),
                  onApply: _reload,
                ),
                _FilterChip(
                  id: 'scheduled',
                  label: 'exams.status.scheduled'.tr(),
                  selected: _filter,
                  onSelect: (v) => setState(() => _filter = v),
                  onApply: _reload,
                ),
                _FilterChip(
                  id: 'completed',
                  label: 'exams.completed'.tr(),
                  selected: _filter,
                  onSelect: (v) => setState(() => _filter = v),
                  onApply: _reload,
                ),
                _FilterChip(
                  id: 'pending',
                  label: 'exams.pending_grades'.tr(),
                  selected: _filter,
                  onSelect: (v) => setState(() => _filter = v),
                  onApply: _reload,
                ),
              ],
            ),
          ),
          Expanded(
            child: ep.state == ExamUiState.loading
                ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
                : ep.state == ExamUiState.error && ep.exams.isEmpty
                    ? Center(
                        child: Text((ep.errorKey ?? 'app.error.generic').tr()),
                      )
                    : ep.exams.isEmpty
                        ? ProfEmptyState(
                            icon: Icons.edit_note_outlined,
                            title: 'exams.list.empty'.tr(),
                            subtitle: 'app.empty.subtitle'.tr(),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            itemCount: _filtered(ep.exams).length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: AppSpacing.sm),
                            itemBuilder: (context, i) {
                              final e = _filtered(ep.exams)[i];
                              return _ExamCard(
                                exam: e,
                                basePath: base,
                                isSchoolAdmin: widget.isSchoolAdmin,
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }

  List<ExamModel> _filtered(List<ExamModel> list) {
    if (_filter == 'pending') {
      return list.where((e) => e.needsGrades).toList();
    }
    return list;
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.id,
    required this.label,
    required this.selected,
    required this.onSelect,
    required this.onApply,
  });

  final String id;
  final String label;
  final String selected;
  final void Function(String) onSelect;
  final Future<void> Function() onApply;

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(label),
      selected: selected == id,
      onSelected: (_) async {
        onSelect(id);
        await onApply();
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({
    required this.exam,
    required this.basePath,
    required this.isSchoolAdmin,
  });

  final ExamModel exam;
  final String basePath;
  final bool isSchoolAdmin;

  Color _borderColor() {
    final hex = exam.subjectColorHex;
    if (hex == null || hex.length < 6) return AppColors.primary;
    try {
      var h = hex.replaceFirst('#', '');
      if (h.length == 6) h = 'FF$h';
      return Color(int.parse(h, radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: _borderColor(), width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    exam.name,
                    style: AppTextStyles.forLocale(
                      context,
                      color: scheme.onSurface,
                      size: 16,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                ProfCard(
                  variant: ProfCardVariant.bordered,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    'exams.type.${exam.type}'.tr(),
                    style: AppTextStyles.forLocale(
                      context,
                      color: scheme.onSurface,
                      size: 11,
                      weight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            Text(
              '${exam.subjectName ?? ''} · ${exam.className ?? ''}',
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.7),
                size: 13,
                weight: FontWeight.w400,
              ),
            ),
            Text(
              '${exam.date} ${exam.startTime ?? ''}',
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface.withValues(alpha: 0.65),
                size: 12,
                weight: FontWeight.w400,
              ),
            ),
            Text(
              'exams.status.${exam.status}'.tr(),
              style: AppTextStyles.forLocale(
                context,
                color: AppColors.secondary,
                size: 12,
                weight: FontWeight.w600,
              ),
            ),
            if (exam.needsGrades)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: ProfButton(
                  label: 'exams.list.enter_marks'.tr(),
                  onPressed: () =>
                      context.push('$basePath/${exam.id}/marks'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
