import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/library/data/models/book_issue_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class LibraryHomeScreen extends StatefulWidget {
  const LibraryHomeScreen({super.key});

  @override
  State<LibraryHomeScreen> createState() => _LibraryHomeScreenState();
}

class _LibraryHomeScreenState extends State<LibraryHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<LibraryProvider>();
      prov.loadBooks();
      prov.loadActiveIssues(status: 'issued');
      prov.loadOverdueIssues();
      prov.loadReport(DateTime.now().month, DateTime.now().year);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final loading = prov.state == LibraryUiState.loading &&
        prov.books.isEmpty;

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          prov.loadBooks();
          prov.loadActiveIssues(status: 'issued');
          prov.loadOverdueIssues();
        },
        child: loading
            ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem)
            : ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: [
                  _StatsRow(prov: prov),
                  const SizedBox(height: AppSpacing.md),
                  _QuickActions(),
                  const SizedBox(height: AppSpacing.md),
                  if (prov.overdueIssues.isNotEmpty) ...[
                    _OverdueBanner(count: prov.overdueCount),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _RecentActivity(issues: prov.activeIssues.take(5).toList()),
                  const SizedBox(height: AppSpacing.md),
                  if (prov.report != null && prov.report!.topBooks.isNotEmpty)
                    _TopBooks(books: prov.report!.topBooks),
                ],
              ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.prov});
  final LibraryProvider prov;

  @override
  Widget build(BuildContext context) {
    final totalBooks = prov.books.length;
    final available = prov.books.where((b) => b.isAvailable).length;
    final issued = prov.activeIssues.length;
    final overdue = prov.overdueCount;

    final items = [
      (
        'library.stats.total'.tr(),
        totalBooks,
        AppColors.primary,
        Icons.library_books_outlined
      ),
      (
        'library.stats.available'.tr(),
        available,
        AppColors.success,
        Icons.check_circle_outline
      ),
      (
        'library.stats.issued'.tr(),
        issued,
        Colors.orange,
        Icons.outbox_outlined
      ),
      (
        'library.stats.overdue'.tr(),
        overdue,
        AppColors.error,
        Icons.warning_amber_outlined
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: AppSpacing.xs,
        crossAxisSpacing: AppSpacing.xs,
        childAspectRatio: 0.85,
      ),
      itemCount: items.length,
      itemBuilder: (ctx, i) {
        final (label, value, color, icon) = items[i];
        return Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(AppRadius.medium),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 4),
              Text(
                '$value',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 8, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final actions = [
      (
        'library.issue.title'.tr(),
        Icons.outbox_outlined,
        AppColors.primary,
        '/school-admin/library/issue'
      ),
      (
        'library.return.title'.tr(),
        Icons.inbox_outlined,
        AppColors.success,
        '/school-admin/library/return'
      ),
      (
        'library.overdue.title'.tr(),
        Icons.warning_amber_outlined,
        AppColors.error,
        '/school-admin/library/overdue'
      ),
    ];

    return Row(
      children: actions.map((a) {
        final (label, icon, color, path) = a;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: actions.indexOf(a) < actions.length - 1
                  ? AppSpacing.xs
                  : 0,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.medium),
              onTap: () => context.push(path),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.md,
                  horizontal: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.08),
                  borderRadius:
                      BorderRadius.circular(AppRadius.medium),
                  border:
                      Border.all(color: color.withValues(alpha: 0.2)),
                ),
                child: Column(
                  children: [
                    Icon(icon, color: color),
                    const SizedBox(height: 4),
                    Text(
                      label,
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: color),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _OverdueBanner extends StatelessWidget {
  const _OverdueBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.medium),
      onTap: () => context.push('/school-admin/library/overdue'),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.medium),
          border:
              Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_outlined,
                color: AppColors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                '$count ${'library.overdue.title'.tr()}',
                style: AppTextStyles.forLocale(
                  context,
                  color: AppColors.error,
                  size: 14,
                  weight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.error),
          ],
        ),
      ),
    );
  }
}

class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.issues});
  final List<BookIssueModel> issues;

  @override
  Widget build(BuildContext context) {
    if (issues.isEmpty) return const SizedBox.shrink();
    final fmt = DateFormat('dd/MM');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'library.issue.title'.tr(),
              style: AppTextStyles.forLocale(
                context,
                size: 14,
                weight: FontWeight.w700,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            TextButton(
              onPressed: () =>
                  context.push('/school-admin/library/catalog'),
              child: Text('app.see_all'.tr()),
            ),
          ],
        ),
        ...issues.map((issue) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor:
                    AppColors.primary.withValues(alpha: 0.1),
                child:
                    const Icon(Icons.book_outlined, color: AppColors.primary),
              ),
              title: Text(
                issue.bookTitle ?? issue.bookId,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${issue.borrowerName ?? issue.borrowerId} · ${fmt.format(issue.issueDate)}',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              trailing: issue.isOverdue
                  ? const Icon(Icons.warning_amber_outlined,
                      color: AppColors.error, size: 18)
                  : Text(
                      fmt.format(issue.dueDate),
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey),
                    ),
            )),
      ],
    );
  }
}

class _TopBooks extends StatelessWidget {
  const _TopBooks({required this.books});
  final List<({String title, int count})> books;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'library.catalog'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...books.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${e.key + 1}',
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        e.value.title,
                        style: AppTextStyles.forLocale(
                          context,
                          size: 13,
                          weight: FontWeight.w400,
                          color:
                              Theme.of(context).colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${e.value.count}×',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
