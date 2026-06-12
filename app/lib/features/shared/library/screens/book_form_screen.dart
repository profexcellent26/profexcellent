import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/library/data/models/book_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';

class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.bookId});
  final String? bookId;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _titleCtrl = TextEditingController();
  final _authorCtrl = TextEditingController();
  final _publisherCtrl = TextEditingController();
  final _isbnCtrl = TextEditingController();
  final _editionCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _copiesCtrl = TextEditingController(text: '1');
  final _descCtrl = TextEditingController();
  final _coverCtrl = TextEditingController();
  final _shelfCtrl = TextEditingController();
  final _digitalUrlCtrl = TextEditingController();

  String? _categoryId;
  String _language = 'fr';
  bool _isDigital = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final prov = context.read<LibraryProvider>();
      prov.loadCategories();
      if (widget.bookId != null) {
        prov.loadBookById(widget.bookId!);
      }
    });
  }

  void _prefillFromBook(BookModel book) {
    _titleCtrl.text = book.title;
    _authorCtrl.text = book.author ?? '';
    _publisherCtrl.text = book.publisher ?? '';
    _isbnCtrl.text = book.isbn ?? '';
    _editionCtrl.text = book.edition ?? '';
    _yearCtrl.text = book.publicationYear?.toString() ?? '';
    _copiesCtrl.text = '${book.totalCopies}';
    _descCtrl.text = book.description ?? '';
    _coverCtrl.text = book.coverUrl ?? '';
    _shelfCtrl.text = book.locationShelf ?? '';
    _digitalUrlCtrl.text = book.digitalUrl ?? '';
    _categoryId = book.categoryId;
    _language = book.language;
    _isDigital = book.isDigital;
  }

  @override
  void dispose() {
    for (final c in [
      _titleCtrl, _authorCtrl, _publisherCtrl, _isbnCtrl, _editionCtrl,
      _yearCtrl, _copiesCtrl, _descCtrl, _coverCtrl, _shelfCtrl,
      _digitalUrlCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final editing = widget.bookId != null;

    // Pre-fill when loaded
    if (editing && prov.selectedBook != null && _titleCtrl.text.isEmpty) {
      _prefillFromBook(prov.selectedBook!);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(editing
            ? 'library.book.edit'.tr()
            : 'library.book.add'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _SectionHeader('library.section.identification'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _titleCtrl, label: 'library.book.title'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _isbnCtrl, label: 'library.book.isbn'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _editionCtrl, label: 'library.book.edition'.tr()),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ProfTextField(
                  controller: _yearCtrl,
                  label: 'library.book.year'.tr(),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ProfTextField(
                  controller: _copiesCtrl,
                  label: 'library.book.copies_total'.tr(),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionHeader('library.section.classification'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _authorCtrl, label: 'library.book.author'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _publisherCtrl, label: 'library.book.publisher'.tr()),
          const SizedBox(height: AppSpacing.sm),
          if (prov.categories.isNotEmpty)
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                labelText: 'library.categories.title'.tr(),
                border: const OutlineInputBorder(),
              ),
              value: _categoryId,
              items: [
                DropdownMenuItem(
                    value: null, child: Text('app.none'.tr())),
                ...prov.categories.map((c) => DropdownMenuItem(
                    value: c.id, child: Text(c.name))),
              ],
              onChanged: (v) => setState(() => _categoryId = v),
            ),
          const SizedBox(height: AppSpacing.sm),
          DropdownButtonFormField<String>(
            decoration: InputDecoration(
              labelText: 'library.book.language'.tr(),
              border: const OutlineInputBorder(),
            ),
            value: _language,
            items: ['fr', 'en', 'ar', 'other'].map((l) =>
                DropdownMenuItem(value: l, child: Text(l.toUpperCase()))).toList(),
            onChanged: (v) => setState(() => _language = v ?? 'fr'),
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(controller: _shelfCtrl, label: 'library.book.shelf'.tr()),
          const SizedBox(height: AppSpacing.md),
          _SectionHeader('library.section.cover'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _coverCtrl,
            label: 'library.book.cover_url'.tr(),
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: AppSpacing.md),
          _SectionHeader('library.section.description'.tr()),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _descCtrl,
            label: 'library.book.description'.tr(),
            maxLines: 4,
          ),
          const SizedBox(height: AppSpacing.sm),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('library.book.digital'.tr()),
            value: _isDigital,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _isDigital = v),
          ),
          if (_isDigital) ...[
            ProfTextField(
              controller: _digitalUrlCtrl,
              label: 'library.book.digital_url'.tr(),
              keyboardType: TextInputType.url,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: prov.state == LibraryUiState.loading
                ? null
                : () => _submit(prov),
            child: prov.state == LibraryUiState.loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : Text('app.save'.tr()),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
      ),
    );
  }

  Future<void> _submit(LibraryProvider prov) async {
    if (_titleCtrl.text.trim().isEmpty) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: 'app.required_fields'.tr(),
      );
      return;
    }
    final data = {
      'title': _titleCtrl.text.trim(),
      if (_authorCtrl.text.trim().isNotEmpty) 'author': _authorCtrl.text.trim(),
      if (_publisherCtrl.text.trim().isNotEmpty)
        'publisher': _publisherCtrl.text.trim(),
      if (_isbnCtrl.text.trim().isNotEmpty) 'isbn': _isbnCtrl.text.trim(),
      if (_editionCtrl.text.trim().isNotEmpty)
        'edition': _editionCtrl.text.trim(),
      if (_yearCtrl.text.trim().isNotEmpty)
        'publication_year': int.tryParse(_yearCtrl.text.trim()),
      'total_copies': int.tryParse(_copiesCtrl.text.trim()) ?? 1,
      if (_descCtrl.text.trim().isNotEmpty)
        'description': _descCtrl.text.trim(),
      if (_coverCtrl.text.trim().isNotEmpty)
        'cover_url': _coverCtrl.text.trim(),
      if (_categoryId != null) 'category_id': _categoryId,
      'language': _language,
      if (_shelfCtrl.text.trim().isNotEmpty)
        'location_shelf': _shelfCtrl.text.trim(),
      'is_digital': _isDigital,
      if (_isDigital && _digitalUrlCtrl.text.trim().isNotEmpty)
        'digital_url': _digitalUrlCtrl.text.trim(),
    };
    if (widget.bookId != null) {
      await prov.updateBook(widget.bookId!, data);
    } else {
      await prov.createBook(data);
    }
    if (!mounted) return;
    if (prov.state == LibraryUiState.error) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'app.error.generic').tr(),
      );
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'app.saved'.tr(),
      );
      context.pop();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTextStyles.forLocale(
        context,
        size: 14,
        weight: FontWeight.w700,
        color: AppColors.primary,
      ),
    );
  }
}
