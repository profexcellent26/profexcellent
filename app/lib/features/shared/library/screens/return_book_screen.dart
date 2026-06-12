import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class ReturnBookScreen extends StatefulWidget {
  const ReturnBookScreen({super.key});

  @override
  State<ReturnBookScreen> createState() => _ReturnBookScreenState();
}

class _ReturnBookScreenState extends State<ReturnBookScreen> {
  BookIssueModel? _selectedIssue;
  String _condition = 'good';
  final _notesCtrl = TextEditingController();
  bool _finePaid = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().loadActiveIssues(status: 'issued');
    });
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final issue = _selectedIssue;
    final now = DateTime.now();
    final daysOverdue = issue != null && now.isAfter(issue.dueDate)
        ? now.difference(issue.dueDate).inDays
        : 0;
    final fine = issue != null
        ? daysOverdue * (prov.settings?.finePerDay ?? 1.0)
        : 0.0;
    final currency = prov.settings?.fineCurrency ?? 'MAD';
    final fmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(title: Text('library.return.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          ProfSearchBar(
            hint: 'library.return.search_borrower'.tr(),
            onSearch: (q) =>
                prov.loadActiveIssues(borrowerId: q, status: 'issued'),
            onChanged: (_) {},
          ),
          const SizedBox(height: AppSpacing.md),
          if (prov.activeIssues.isNotEmpty && issue == null) ...[
            Text(
              'library.issue.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            ...prov.activeIssues.map((i) => _IssueTile(
                  issue: i,
                  onSelect: () => setState(() => _selectedIssue = i),
                )),
          ],
          if (issue != null) ...[
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.book_outlined,
                          color: AppColors.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          issue.bookTitle ?? issue.bookId,
                          style: AppTextStyles.forLocale(
                            context,
                            size: 15,
                            weight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () =>
                            setState(() => _selectedIssue = null),
                      ),
                    ],
                  ),
                  Text(
                    '${issue.borrowerName ?? issue.borrowerId} · ${issue.borrowerType}',
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                  Text(
                    '${'library.issue.due_date'.tr()}: ${fmt.format(issue.dueDate)}',
                    style: TextStyle(
                      fontSize: 12,
                      color: daysOverdue > 0 ? AppColors.error : Colors.grey,
                      fontWeight: daysOverdue > 0
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                  if (daysOverdue > 0) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius:
                            BorderRadius.circular(AppRadius.small),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_outlined,
                              color: AppColors.error, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            '$daysOverdue ${'library.overdue.days'.tr()} · ${'library.return.fine'.tr()}: $fine $currency',
                            style: const TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                                fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'library.return.condition'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 14,
                weight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'good',
                  label: Text('library.return.condition.good'.tr()),
                  icon: const Icon(Icons.check_circle_outline),
                ),
                ButtonSegment(
                  value: 'damaged',
                  label: Text('library.return.condition.damaged'.tr()),
                  icon: const Icon(Icons.warning_outlined),
                ),
                ButtonSegment(
                  value: 'lost',
                  label: Text('library.return.condition.lost'.tr()),
                  icon: const Icon(Icons.cancel_outlined),
                ),
              ],
              selected: {_condition},
              onSelectionChanged: (s) =>
                  setState(() => _condition = s.first),
            ),
            const SizedBox(height: AppSpacing.sm),
            ProfTextField(
              controller: _notesCtrl,
              label: 'app.notes'.tr(),
              maxLines: 2,
            ),
            if (fine > 0) ...[
              const SizedBox(height: AppSpacing.sm),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  '${'library.return.fine_paid'.tr()} ($fine $currency)',
                  style: AppTextStyles.forLocale(
                    context,
                    size: 14,
                    weight: FontWeight.w400,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                value: _finePaid,
                activeColor: AppColors.success,
                onChanged: (v) => setState(() => _finePaid = v),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.inbox_outlined),
              label: Text('library.return.title'.tr()),
              onPressed: prov.state == LibraryUiState.loading
                  ? null
                  : () => _submit(prov, fine),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _submit(LibraryProvider prov, double fine) async {
    if (_selectedIssue == null) return;
    final returned = await prov.returnBook(
      _selectedIssue!.id,
      _condition,
      _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );
    if (!mounted) return;
    if (returned != null) {
      if (_finePaid && fine > 0) {
        await prov.payFine(_selectedIssue!.id, fine);
      }
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'library.return.success'.tr(),
      );
      setState(() {
        _selectedIssue = null;
        _condition = 'good';
        _notesCtrl.clear();
        _finePaid = false;
      });
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    }
  }
}

class _IssueTile extends StatelessWidget {
  const _IssueTile({required this.issue, required this.onSelect});
  final BookIssueModel issue;
  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM/yyyy');
    final overdue = DateTime.now().isAfter(issue.dueDate);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: overdue
            ? AppColors.error.withValues(alpha: 0.1)
            : AppColors.primary.withValues(alpha: 0.1),
        child: Icon(
          Icons.book_outlined,
          color: overdue ? AppColors.error : AppColors.primary,
        ),
      ),
      title: Text(issue.bookTitle ?? issue.bookId,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${issue.borrowerName ?? issue.borrowerId} · ${fmt.format(issue.dueDate)}',
        style: TextStyle(
          fontSize: 12,
          color: overdue ? AppColors.error : Colors.grey,
        ),
      ),
      trailing: TextButton(
        onPressed: onSelect,
        child: Text('library.return.title'.tr()),
      ),
    );
  }
}
