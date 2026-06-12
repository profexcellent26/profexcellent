import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/library/data/models/book_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class BooksCatalogScreen extends StatefulWidget {
  const BooksCatalogScreen({super.key});

  @override
  State<BooksCatalogScreen> createState() => _BooksCatalogScreenState();
}

class _BooksCatalogScreenState extends State<BooksCatalogScreen> {
  final _scroll = ScrollController();
  String _query = '';
  String? _categoryId;
  String? _language;
  bool? _isDigital;
  bool _gridView = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<LibraryProvider>();
      prov.loadCategories();
      prov.loadBooks();
    });
  }

  void _onScroll() {
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 200) {
      context.read<LibraryProvider>().loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _applyFilters() {
    context.read<LibraryProvider>().loadBooks(
          search: _query.isEmpty ? null : _query,
          categoryId: _categoryId,
          language: _language,
          isDigital: _isDigital,
        );
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('library.catalog'.tr()),
        actions: [
          IconButton(
            icon: Icon(
                _gridView ? Icons.list_outlined : Icons.grid_view_outlined),
            onPressed: () => setState(() => _gridView = !_gridView),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/school-admin/library/books/new'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: Text('library.book.add'.tr()),
      ),
      body: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.md, AppSpacing.md, AppSpacing.md, 0),
            sliver: SliverToBoxAdapter(
              child: ProfSearchBar(
                hint: 'library.book.search'.tr(),
                onSearch: (q) {
                  _query = q;
                  _applyFilters();
                },
                onChanged: (q) => _query = q,
              ),
            ),
          ),
          // Category chips
          SliverPadding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            sliver: SliverToBoxAdapter(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ProfChip(
                      label: 'app.all'.tr(),
                      variant: ProfChipVariant.filter,
                      selected: _categoryId == null,
                      onSelected: (_) {
                        setState(() => _categoryId = null);
                        _applyFilters();
                      },
                    ),
                    ...prov.categories.map((c) => Padding(
                          padding: const EdgeInsets.only(left: AppSpacing.xs),
                          child: ProfChip(
                            label: c.name,
                            variant: ProfChipVariant.filter,
                            selected: _categoryId == c.id,
                            onSelected: (_) {
                              setState(() => _categoryId = c.id);
                              _applyFilters();
                            },
                          ),
                        )),
                  ],
                ),
              ),
            ),
          ),
          // Language + digital filters
          SliverPadding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.xs),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  ...[null, 'fr', 'en', 'ar'].map((l) => Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: ProfChip(
                          label: l == null
                              ? 'app.all'.tr()
                              : l.toUpperCase(),
                          variant: ProfChipVariant.filter,
                          selected: _language == l,
                          onSelected: (_) {
                            setState(() => _language = l);
                            _applyFilters();
                          },
                        ),
                      )),
                  const Spacer(),
                  ProfChip(
                    label: 'library.book.digital'.tr(),
                    variant: ProfChipVariant.filter,
                    selected: _isDigital == true,
                    onSelected: (_) {
                      setState(() =>
                          _isDigital = _isDigital == true ? null : true);
                      _applyFilters();
                    },
                  ),
                ],
              ),
            ),
          ),
          // Book list/grid
          if (prov.state == LibraryUiState.loading && prov.books.isEmpty)
            const SliverFillRemaining(
              child: ProfSkeletonLoader(variant: ProfSkeletonVariant.listItem),
            )
          else if (prov.state == LibraryUiState.error)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text((prov.errorKey ?? 'app.error.generic').tr(),
                        style: const TextStyle(color: AppColors.error)),
                    TextButton(
                        onPressed: prov.loadBooks,
                        child: Text('app.retry'.tr())),
                  ],
                ),
              ),
            )
          else if (prov.books.isEmpty)
            SliverFillRemaining(
              child: ProfEmptyState(
                icon: Icons.library_books_outlined,
                title: 'library.empty.title'.tr(),
                subtitle: 'library.empty.subtitle'.tr(),
              ),
            )
          else if (_gridView)
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverGrid(
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: AppSpacing.sm,
                  crossAxisSpacing: AppSpacing.sm,
                  childAspectRatio: 0.62,
                ),
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => _BookGridCard(book: prov.books[i]),
                  childCount: prov.books.length,
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(AppSpacing.md),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _BookListCard(book: prov.books[i]),
                  ),
                  childCount: prov.books.length,
                ),
              ),
            ),
          if (prov.loadingMore)
            const SliverPadding(
              padding: EdgeInsets.all(AppSpacing.md),
              sliver: SliverToBoxAdapter(
                child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
              ),
            ),
        ],
      ),
    );
  }
}

class _BookGridCard extends StatelessWidget {
  const _BookGridCard({required this.book});
  final BookModel book;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/school-admin/library/books/${book.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.medium),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.medium)),
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: book.coverUrl != null
                    ? Image.network(
                        book.coverUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _PlaceholderCover(),
                      )
                    : _PlaceholderCover(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: AppTextStyles.forLocale(
                      context,
                      size: 12,
                      weight: FontWeight.w700,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (book.author != null)
                    Text(
                      book.author!,
                      style: const TextStyle(fontSize: 10, color: Colors.grey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 4),
                  _AvailabilityDot(book: book),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookListCard extends StatelessWidget {
  const _BookListCard({required this.book});
  final BookModel book;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(AppRadius.medium),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.medium),
        onTap: () =>
            context.push('/school-admin/library/books/${book.id}'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.small),
                child: SizedBox(
                  width: 50,
                  height: 70,
                  child: book.coverUrl != null
                      ? Image.network(book.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => _PlaceholderCover())
                      : _PlaceholderCover(),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: AppTextStyles.forLocale(
                        context,
                        size: 14,
                        weight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (book.author != null)
                      Text(
                        book.author!,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.grey),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _AvailabilityDot(book: book),
                        const Spacer(),
                        if (book.categoryName != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primary
                                  .withValues(alpha: 0.1),
                              borderRadius:
                                  BorderRadius.circular(AppRadius.small),
                            ),
                            child: Text(
                              book.categoryName!,
                              style: const TextStyle(
                                  fontSize: 9, color: AppColors.primary),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailabilityDot extends StatelessWidget {
  const _AvailabilityDot({required this.book});
  final BookModel book;

  @override
  Widget build(BuildContext context) {
    final (color, label) = book.isDigital
        ? (AppColors.secondary, 'library.book.digital'.tr())
        : book.isAvailable
            ? (AppColors.success, '${book.availableCopies}/${book.totalCopies}')
            : (AppColors.error, 'library.book.availability.all_issued'.tr());
    return Row(
      children: [
        Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 10, color: color)),
      ],
    );
  }
}

class _PlaceholderCover extends StatelessWidget {
  const _PlaceholderCover();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.08),
      child: const Center(
        child: Icon(Icons.book_outlined, color: AppColors.primary, size: 28),
      ),
    );
  }
}
