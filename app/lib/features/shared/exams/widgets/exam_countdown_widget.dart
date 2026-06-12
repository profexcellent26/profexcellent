import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/exams/data/models/exam_model.dart';

/// Next upcoming exam summary for dashboards.
class ExamCountdownWidget extends StatelessWidget {
  const ExamCountdownWidget({
    super.key,
    required this.exam,
  });

  final ExamModel exam;

  Color _accent() {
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
    final dt = DateTime.tryParse(exam.date) ?? DateTime.now();
    final now = DateTime.now();
    final diff = dt.difference(DateTime(now.year, now.month, now.day)).inDays;

    return ProfCard(
      variant: ProfCardVariant.elevated,
      child: Row(
        children: [
          Container(
            width: 6,
            height: 56,
            decoration: BoxDecoration(
              color: _accent(),
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dashboard_cards.next_exam'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface.withValues(alpha: 0.65),
                    size: 12,
                    weight: FontWeight.w500,
                  ),
                ),
                Text(
                  exam.name,
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface,
                    size: 16,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${exam.date} · ${exam.startTime ?? ''} · ${diff >= 0 ? '${diff}d' : '—'}',
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface.withValues(alpha: 0.65),
                    size: 12,
                    weight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
