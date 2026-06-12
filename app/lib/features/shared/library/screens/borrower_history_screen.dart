import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class BorrowerHistoryScreen extends StatefulWidget {
  const BorrowerHistoryScreen({
    super.key,
    required this.borrowerId,
    required this.borrowerType,
    this.borrowerName,
  });
  final String borrowerId;
  final String borrowerType;
  final String? borrowerName;

  @override
  State<BorrowerHistoryScreen> createState() =>
      _BorrowerHistoryScreenState();
}

class _BorrowerHistoryScreenState extends State<BorrowerHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context
          .read<LibraryProvider>()
          .loadBorrowerHistory(widget.borrowerId, widget.borrowerType);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final loading = prov.state == LibraryUiState.loading &&
        prov.borrowerHistory.isEmpty;

    final current = prov.borrowerHistory
        .where((i) => i.status == 'issued' || i.status == 'overdue')
        .toList();
    final past = prov.borrowerHistory
        .where((i) => i.status == 'returned' || i.status == 'lost')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.borrowerName ?? 'library.history.title'.tr()),
      ),
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
          : prov.borrowerHistory.isEmpty
              ? ProfEmptyState(
                  icon: Icons.history_outlined,
                  title: 'library.history.empty'.tr(),
                  subtitle: 'library.history.empty_subtitle'.tr(),
                )
              : ListView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  children: [
                    if (current.isNotEmpty) ...[
                      Text(
                        'library.history.current'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          size: 14,
                          weight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...current.map((i) => _HistoryTile(issue: i)),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    if (past.isNotEmpty) ...[
                      Text(
                        'library.history.title'.tr(),
                        style: AppTextStyles.forLocale(
                          context,
                          size: 14,
                          weight: FontWeight.w700,
                          color:
                              Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      ...past.map((i) => _HistoryTile(issue: i)),
                    ],
                  ],
                ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.issue});
  final BookIssueModel issue;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final (statusColor, statusBg) = switch (issue.status) {
      'returned' => (
          AppColors.success,
          AppColors.success.withValues(alpha: 0.08)
        ),
      'overdue' => (AppColors.error, AppColors.error.withValues(alpha: 0.08)),
      'lost' => (Colors.red.shade900, Colors.red.shade50),
      _ => (AppColors.primary, AppColors.primary.withValues(alpha: 0.08)),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: statusBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: statusColor),
                ),
                child: Icon(
                  issue.status == 'returned'
                      ? Icons.check
                      : issue.status == 'lost'
                          ? Icons.close
                          : Icons.book_outlined,
                  size: 14,
                  color: statusColor,
                ),
              ),
              Container(
                width: 2,
                height: 40,
                color: Colors.grey.withValues(alpha: 0.2),
              ),
            ],
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  issue.bookTitle ?? issue.bookId,
                  style: AppTextStyles.forLocale(
                    context,
                    size: 13,
                    weight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${fmt.format(issue.issueDate)} → ${issue.returnDate != null ? fmt.format(issue.returnDate!) : fmt.format(issue.dueDate)}',
                  style: const TextStyle(
                      fontSize: 11, color: Colors.grey),
                ),
                if (issue.fineAmount > 0)
                  Text(
                    '${'library.return.fine'.tr()}: ${issue.fineAmount.toStringAsFixed(2)} · ${issue.finePaid ? '✓' : '✗'}',
                    style: TextStyle(
                        fontSize: 11,
                        color: issue.finePaid
                            ? AppColors.success
                            : AppColors.error),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
