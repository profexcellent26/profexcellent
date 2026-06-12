import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_dialog.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({super.key, required this.bookId});
  final String bookId;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  bool _expandDesc = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().loadBookById(widget.bookId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final book = prov.selectedBook;
    final loading = prov.state == LibraryUiState.loading && book == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(book?.title ?? 'library.book.title'.tr()),
        actions: [
          if (book != null)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push('/school-admin/library/books/${book.id}/edit'),
            ),
          if (book != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              onPressed: () => _confirmDelete(context, prov),
            ),
        ],
      ),
      body: loading
          ? const ProfSkeletonLoader(variant: ProfSkeletonVariant.profile)
          : book == null
              ? Center(child: Text('app.error.not_found'.tr()))
              : ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    // Hero cover
                    Hero(
                      tag: 'book-cover-${book.id}',
                      child: Container(
                        height: 220,
                        color:
                            AppColors.primary.withValues(alpha: 0.06),
                        child: book.coverUrl != null
                            ? Image.network(book.coverUrl!,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Icon(
                                    Icons.book_outlined,
                                    size: 80,
                                    color: AppColors.primary))
                            : const Icon(Icons.book_outlined,
                                size: 80, color: AppColors.primary),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Title + category
                          Text(
                            book.title,
                            style: AppTextStyles.forLocale(
                              context,
                              size: 20,
                              weight: FontWeight.w900,
                              color:
                                  Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                          if (book.author != null)
                            Text(
                              book.author!,
                              style: AppTextStyles.forLocale(
                                context,
                                size: 14,
                                weight: FontWeight.w400,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          const SizedBox(height: AppSpacing.sm),
                          Row(
                            children: [
                              if (book.categoryName != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.small),
                                  ),
                                  child: Text(
                                    book.categoryName!,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600),
                                  ),
                                ),
                              const SizedBox(width: AppSpacing.xs),
                              _StatusBadge(status: book.status,
                                  available: book.availableCopies),
                              if (book.isDigital) ...[
                                const SizedBox(width: AppSpacing.xs),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: AppColors.secondary
                                        .withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(
                                        AppRadius.small),
                                  ),
                                  child: const Icon(
                                      Icons.tablet_mac_outlined,
                                      size: 12,
                                      color: AppColors.secondary),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          // Info grid
                          _InfoGrid(book: book),
                          const SizedBox(height: AppSpacing.md),
                          // Description
                          if (book.description != null &&
                              book.description!.isNotEmpty) ...[
                            Text(
                              'library.book.description'.tr(),
                              style: AppTextStyles.forLocale(
                                context,
                                size: 14,
                                weight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              book.description!,
                              style: AppTextStyles.forLocale(
                                context,
                                size: 13,
                                weight: FontWeight.w400,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                              ),
                              maxLines: _expandDesc ? null : 3,
                              overflow: _expandDesc
                                  ? null
                                  : TextOverflow.ellipsis,
                            ),
                            TextButton(
                              onPressed: () => setState(
                                  () => _expandDesc = !_expandDesc),
                              child: Text(_expandDesc
                                  ? 'app.show_less'.tr()
                                  : 'app.show_more'.tr()),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          // Actions
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: Colors.white,
                                    minimumSize:
                                        const Size.fromHeight(44),
                                  ),
                                  icon: const Icon(Icons.outbox_outlined),
                                  label: Text('library.issue.title'.tr()),
                                  onPressed: book.isAvailable
                                      ? () => context.push(
                                          '/school-admin/library/issue',
                                          extra: book)
                                      : null,
                                ),
                              ),
                              if (book.isDigital &&
                                  book.digitalUrl != null) ...[
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    icon: const Icon(
                                        Icons.open_in_new_outlined),
                                    label: Text(
                                        'library.book.read_online'.tr()),
                                    onPressed: () {},
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  void _confirmDelete(BuildContext ctx, LibraryProvider prov) {
    ProfDialog.show(
      ctx,
      variant: ProfDialogVariant.warning,
      title: 'app.delete'.tr(),
      message: 'library.book.delete_confirm'.tr(),
      confirmLabel: 'app.delete'.tr(),
      onConfirm: () async {
        Navigator.of(ctx).pop();
        await prov.deleteBook(widget.bookId);
        if (!mounted) return;
        if (prov.errorKey == null) {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.success,
            message: 'library.book.deleted'.tr(),
          );
          context.pop();
        } else {
          ProfSnackbar.show(
            context,
            variant: ProfSnackbarVariant.error,
            message: (prov.errorKey ?? 'app.error.generic').tr(),
          );
        }
      },
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.available});
  final String status;
  final int available;

  @override
  Widget build(BuildContext context) {
    final (color, bg, label) = switch (status) {
      'all_issued' => (
          AppColors.error,
          AppColors.error.withValues(alpha: 0.1),
          'library.book.availability.all_issued'.tr()
        ),
      'discontinued' => (
          Colors.grey,
          Colors.grey.withValues(alpha: 0.1),
          'library.book.status.discontinued'.tr()
        ),
      _ => (
          AppColors.success,
          AppColors.success.withValues(alpha: 0.1),
          '$available ${'library.book.copies_available'.tr()}'
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.small),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  const _InfoGrid({required this.book});
  final dynamic book;

  @override
  Widget build(BuildContext context) {
    final items = [
      if (book.isbn != null) ('ISBN', book.isbn!),
      if (book.edition != null) ('library.book.edition'.tr(), book.edition!),
      if (book.publicationYear != null)
        ('library.book.year'.tr(), '${book.publicationYear}'),
      ('library.book.language'.tr(), book.language.toUpperCase()),
      if (book.locationShelf != null)
        ('library.book.shelf'.tr(), book.locationShelf!),
      ('library.book.copies_total'.tr(), '${book.totalCopies}'),
    ];
    return ProfCard(
      variant: ProfCardVariant.bordered,
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        children: items.map((item) {
          final (label, value) = item;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
              Text(
                value,
                style: AppTextStyles.forLocale(
                  context,
                  size: 13,
                  weight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
