import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_chip.dart';
import 'package:profexcellent/core/widgets/prof_search_bar.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/library/data/models/book_model.dart';
import 'package:profexcellent/features/shared/library/providers/library_provider.dart';
import 'package:profexcellent/features/shared/students/providers/student_provider.dart';

class IssueBookScreen extends StatefulWidget {
  const IssueBookScreen({super.key, this.preselectedBook});
  final BookModel? preselectedBook;

  @override
  State<IssueBookScreen> createState() => _IssueBookScreenState();
}

class _IssueBookScreenState extends State<IssueBookScreen> {
  BookModel? _selectedBook;
  String _borrowerType = 'student';
  String? _borrowerId;
  DateTime? _dueDate;
  final _borrowerSearchCtrl = TextEditingController();
  bool _qrMode = false;

  @override
  void initState() {
    super.initState();
    _selectedBook = widget.preselectedBook;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LibraryProvider>().loadBooks();
      context.read<StudentProvider>().loadClasses();
    });
  }

  @override
  void dispose() {
    _borrowerSearchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<LibraryProvider>();
    final settings = prov.settings;
    final defaultDays = settings?.loanDurationDays ?? 14;

    return Scaffold(
      appBar: AppBar(title: Text('library.issue.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          // Book selection
          Text(
            'library.issue.book_search'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: ProfChip(
                  label: 'library.issue.book_search'.tr(),
                  variant: ProfChipVariant.filter,
                  selected: !_qrMode,
                  onSelected: (_) => setState(() => _qrMode = false),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: ProfChip(
                  label: 'library.issue.scan_qr'.tr(),
                  variant: ProfChipVariant.filter,
                  selected: _qrMode,
                  onSelected: (_) => setState(() => _qrMode = true),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (!_qrMode)
            ProfSearchBar(
              hint: 'library.book.search'.tr(),
              onSearch: (q) => prov.loadBooks(search: q),
              onChanged: (_) {},
            )
          else
            _QrScannerPlaceholder(
              onScanned: (code) async {
                final book = await prov.loadBookByQr(code);
                if (book != null) setState(() => _selectedBook = book);
              },
            ),
          if (!_qrMode && _selectedBook == null && prov.books.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: prov.books.take(10).length,
                separatorBuilder: (_, __) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (ctx, i) {
                  final b = prov.books[i];
                  return GestureDetector(
                    onTap: b.isAvailable
                        ? () => setState(() => _selectedBook = b)
                        : null,
                    child: Opacity(
                      opacity: b.isAvailable ? 1.0 : 0.4,
                      child: Container(
                        width: 100,
                        decoration: BoxDecoration(
                          color: Theme.of(ctx).colorScheme.surface,
                          borderRadius:
                              BorderRadius.circular(AppRadius.medium),
                          border: Border.all(
                            color: Colors.grey.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: b.coverUrl != null
                                  ? ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(AppRadius.medium)),
                                      child: Image.network(b.coverUrl!,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.book_outlined,
                                                  color: AppColors.primary)))
                                  : const Icon(Icons.book_outlined,
                                      color: AppColors.primary),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(4),
                              child: Text(
                                b.title,
                                style: const TextStyle(fontSize: 10),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
          if (_selectedBook != null) ...[
            const SizedBox(height: AppSpacing.sm),
            ProfCard(
              variant: ProfCardVariant.bordered,
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline,
                      color: AppColors.success),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _selectedBook!.title,
                          style: AppTextStyles.forLocale(
                            context,
                            size: 14,
                            weight: FontWeight.w700,
                            color:
                                Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          '${_selectedBook!.availableCopies} ${'library.book.copies_available'.tr()}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.success),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () =>
                        setState(() => _selectedBook = null),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          // Borrower
          Text(
            'library.issue.borrower'.tr(),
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
                value: 'student',
                label:
                    Text('library.issue.borrower_type.student'.tr()),
                icon: const Icon(Icons.school_outlined),
              ),
              ButtonSegment(
                value: 'staff',
                label:
                    Text('library.issue.borrower_type.staff'.tr()),
                icon: const Icon(Icons.badge_outlined),
              ),
            ],
            selected: {_borrowerType},
            onSelectionChanged: (s) {
              setState(() {
                _borrowerType = s.first;
                _borrowerId = null;
              });
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          ProfTextField(
            controller: _borrowerSearchCtrl,
            label: 'app.search'.tr(),
            onChanged: (_) {},
          ),
          // Due date
          const SizedBox(height: AppSpacing.md),
          Text(
            'library.issue.due_date'.tr(),
            style: AppTextStyles.forLocale(
              context,
              size: 14,
              weight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.small),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _dueDate ??
                    DateTime.now()
                        .add(Duration(days: defaultDays)),
                firstDate: DateTime.now(),
                lastDate: DateTime.now()
                    .add(const Duration(days: 365)),
              );
              if (d != null) setState(() => _dueDate = d);
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'library.issue.due_date'.tr(),
                border: const OutlineInputBorder(),
                suffixIcon: const Icon(Icons.calendar_today_outlined),
              ),
              child: Text(
                _dueDate != null
                    ? DateFormat('dd/MM/yyyy').format(_dueDate!)
                    : DateFormat('dd/MM/yyyy').format(
                        DateTime.now().add(Duration(days: defaultDays))),
                style: AppTextStyles.forLocale(
                  context,
                  size: 14,
                  weight: FontWeight.w400,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.outbox_outlined),
            label: Text('library.issue.title'.tr()),
            onPressed: _selectedBook == null
                ? null
                : () => _submit(prov),
          ),
        ],
      ),
    );
  }

  Future<void> _submit(LibraryProvider prov) async {
    if (_selectedBook == null) return;
    final defaultDays = prov.settings?.loanDurationDays ?? 14;
    final dueDate =
        _dueDate ?? DateTime.now().add(Duration(days: defaultDays));

    final issue = await prov.issueBook({
      'book_id': _selectedBook!.id,
      'borrower_id': _borrowerId ?? '1',
      'borrower_type': _borrowerType,
      'due_date': DateFormat('yyyy-MM-dd').format(dueDate),
    });
    if (!mounted) return;
    if (issue != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.success,
        message: 'library.issue.success'.tr(),
      );
      setState(() {
        _selectedBook = null;
        _borrowerId = null;
        _dueDate = null;
      });
    } else {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: (prov.errorKey ?? 'library.issue.not_available').tr(),
      );
    }
  }
}

class _QrScannerPlaceholder extends StatelessWidget {
  const _QrScannerPlaceholder({required this.onScanned});
  final void Function(String) onScanned;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(AppRadius.medium),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.qr_code_scanner, color: Colors.white, size: 48),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'library.issue.scan_qr'.tr(),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: () => onScanned('TEST-QR'),
              child: Text('app.simulate'.tr(),
                  style: const TextStyle(color: Colors.white70)),
            ),
          ],
        ),
      ),
    );
  }
}

