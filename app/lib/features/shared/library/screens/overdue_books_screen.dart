import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class OverdueBooksScreen extends StatefulWidget {
  const OverdueBooksScreen({super.key});

  @override
  State<OverdueBooksScreen> createState() => _OverdueBooksScreenState();
}

class _OverdueBooksScreenState extends State<OverdueBooksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().loadOverdueIssues();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final loading = prov.state == LibraryUiState.loading &&
        prov.overdueIssues.isEmpty;
    final currency = prov.settings?.fineCurrency ?? 'MAD';

    return Scaffold(
      appBar: AppBar(
        title: Text('library.overdue.title'.tr()),
        actions: [
          if (prov.overdueIssues.isNotEmpty)
            TextButton.icon(
              icon: const Icon(Icons.send_outlined, color: Colors.white),
              label: Text(
                'library.overdue.send_all_reminders'.tr(),
                style: const TextStyle(color: Colors.white),
              ),
              onPressed: () => _sendAllReminders(context),
            ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : prov.overdueIssues.isEmpty
              ? ProfEmptyState(
                  icon: Icons.check_circle_outline,
                  title: 'library.overdue.empty'.tr(),
                  subtitle: 'library.overdue.empty_subtitle'.tr(),
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: prov.loadOverdueIssues,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: prov.overdueIssues.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (ctx, i) => _OverdueCard(
                      issue: prov.overdueIssues[i],
                      currency: currency,
                      finePerDay: prov.settings?.finePerDay ?? 1.0,
                      onSendReminder: () =>
                          _sendReminder(prov.overdueIssues[i]),
                    ),
                  ),
                ),
    );
  }

  void _sendReminder(BookIssueModel issue) {
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.info,
      message: 'library.overdue.reminder_sent'.tr(),
    );
  }

  void _sendAllReminders(BuildContext ctx) {
    ProfSnackbar.show(
      context,
      variant: ProfSnackbarVariant.info,
      message: 'library.overdue.all_reminders_sent'.tr(),
    );
  }
}

class _OverdueCard extends StatelessWidget {
  const _OverdueCard({
    required this.issue,
    required this.currency,
    required this.finePerDay,
    required this.onSendReminder,
  });
  final BookIssueModel issue;
  final String currency;
  final double finePerDay;
  final VoidCallback onSendReminder;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final daysOverdue = issue.daysOverdue > 0
        ? issue.daysOverdue
        : DateTime.now().difference(issue.dueDate).inDays.clamp(0, 999);
    final fine = (issue.fineAmount > 0
            ? issue.fineAmount
            : daysOverdue * finePerDay)
        .toStringAsFixed(2);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(AppRadius.medium),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    issue.bookTitle ?? issue.bookId,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 15,
                      weight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius:
                        BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    '+$daysOverdue ${'library.overdue.days'.tr()}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              issue.borrowerName ?? issue.borrowerId,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
            Text(
              '${'library.issue.due_date'.tr()}: ${fmt.format(issue.dueDate)}',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.error,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${'library.overdue.fine_accrued'.tr()}: $fine $currency',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.error),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.send_outlined,
                      size: 14, color: AppColors.primary),
                  label: Text(
                    'library.overdue.send_reminder'.tr(),
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.primary),
                  ),
                  onPressed: onSendReminder,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
