import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_skeleton_loader.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_payment_model.dart';
import 'package:profexcellent/features/shared/fees/providers/fees_provider.dart';
import 'package:profexcellent/features/shared/fees/services/fee_invoice_pdf_service.dart';
import 'package:profexcellent/features/shared/fees/widgets/fee_invoice_view.dart';
import 'package:profexcellent/features/shared/fees/widgets/fee_status_badge.dart';
import 'package:profexcellent/features/shared/fees/widgets/record_payment_sheet.dart';

class StudentFeesDetailScreen extends StatefulWidget {
  const StudentFeesDetailScreen({
    super.key,
    required this.studentId,
    this.readOnly = false,
  });

  final String studentId;
  final bool readOnly;

  @override
  State<StudentFeesDetailScreen> createState() =>
      _StudentFeesDetailScreenState();
}

class _StudentFeesDetailScreenState extends State<StudentFeesDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeesProvider>().loadStudentFees(widget.studentId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<FeesProvider>();
    final d = prov.detail;

    return Scaffold(
      appBar: AppBar(
        title: Text('fees_module.student_detail'.tr()),
        actions: [
          if (d != null)
            IconButton(
              tooltip: 'fees_module.preview_pdf'.tr(),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              onPressed: prov.paymentSubmitting
                  ? null
                  : () => _previewLatestPdf(context, d.account, d.payments),
            ),
        ],
      ),
      floatingActionButton: widget.readOnly ||
              d == null ||
              d.account.balance <= 0
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openPayment(context, d.account),
              icon: const Icon(Icons.payments_outlined),
              label: Text('fees_module.record_payment'.tr()),
            ),
      body: _body(prov),
    );
  }

  Widget _body(FeesProvider prov) {
    if (prov.detailLoading && prov.detail == null) {
      return const ProfSkeletonLoader();
    }
    if (prov.detailErrorKey != null && prov.detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(prov.detailErrorKey?.tr() ?? 'app.error.generic'.tr()),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                onPressed: () =>
                    prov.loadStudentFees(widget.studentId, forceRefresh: true),
                child: Text('app.retry'.tr()),
              ),
            ],
          ),
        ),
      );
    }
    final d = prov.detail;
    if (d == null) {
      return const SizedBox.shrink();
    }
    final cur = d.account.currency ?? 'MAD';
    final fmt = NumberFormat.currency(symbol: '', decimalDigits: 2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prov.paymentSubmitting)
          const LinearProgressIndicator(minHeight: 3),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                prov.loadStudentFees(widget.studentId, forceRefresh: true),
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
          ProfCard(
            variant: ProfCardVariant.elevated,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.account.studentName,
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 20,
                    weight: FontWeight.w800,
                  ),
                ),
                if (d.account.className != null)
                  Text(
                    d.account.className!,
                    style: AppTextStyles.forLocale(
                      context,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.65),
                      size: 14,
                      weight: FontWeight.w400,
                    ),
                  ),
                const Divider(height: AppSpacing.lg),
                _metric(
                  context,
                  'fees_module.total_due'.tr(),
                  '${fmt.format(d.account.totalDue)} $cur',
                ),
                _metric(
                  context,
                  'fees_module.total_paid'.tr(),
                  '${fmt.format(d.account.totalPaid)} $cur',
                ),
                _metric(
                  context,
                  'fees_module.balance'.tr(),
                  '${fmt.format(d.account.balance)} $cur',
                  emphasize: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'fees_module.charges'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 16,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (d.charges.isEmpty)
            Text('app.empty.subtitle'.tr())
          else
            ...d.charges.map(
              (c) => ProfCard(
                child: ListTile(
                  title: Text(c.label),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          FeeStatusBadge(
                            serverStatus: c.status,
                            dueDate: c.dueDate,
                            balance: null,
                          ),
                          if (c.dueDate != null)
                            Text(
                              DateFormat.yMMMd(context.locale.toString())
                                  .format(c.dueDate!),
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                                fontSize: 13,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  isThreeLine: true,
                  trailing: Text(
                    '${fmt.format(c.amount)} $cur',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'fees_module.payment_history'.tr(),
            style: AppTextStyles.forLocale(
              context,
              color: Theme.of(context).colorScheme.onSurface,
              size: 16,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (d.payments.isEmpty)
            Text('app.empty.subtitle'.tr())
          else
            ...d.payments.map(
              (p) => ProfCard(
                child: ListTile(
                  title: Text(
                    '${fmt.format(p.amount)} $cur · ${_paymentMethodLabel(p.method)}',
                  ),
                  subtitle: Text(
                    '${DateFormat.yMMMd(context.locale.toString()).format(p.paidAt)} ${DateFormat.jm(context.locale.toString()).format(p.paidAt)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'fees_module.preview_pdf'.tr(),
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        onPressed: prov.paymentSubmitting
                            ? null
                            : () => _openPdfPreview(context, d.account, p),
                      ),
                      IconButton(
                        tooltip: 'fees_module.invoice'.tr(),
                        icon: const Icon(Icons.receipt_long_outlined),
                        onPressed: () => _showInvoice(context, d.account, p),
                      ),
                    ],
                  ),
                ),
              ),
            ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _paymentMethodLabel(String method) {
    switch (method) {
      case 'cash':
        return 'fees_module.payment_methods.cash'.tr();
      case 'card':
        return 'fees_module.payment_methods.card'.tr();
      case 'bank_transfer':
        return 'fees_module.payment_methods.bank_transfer'.tr();
      default:
        return method;
    }
  }

  Future<void> _openPdfPreview(
    BuildContext context,
    FeeAccountModel account,
    FeePaymentModel payment,
  ) async {
    final bytes = await FeeInvoicePdfService.buildInvoicePdf(
      account: account,
      payment: payment,
    );
    if (!context.mounted) return;
    await FeeInvoicePdfService.previewPdf(bytes);
  }

  Future<void> _previewLatestPdf(
    BuildContext context,
    FeeAccountModel account,
    List<FeePaymentModel> payments,
  ) async {
    if (payments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('app.empty.subtitle'.tr())),
      );
      return;
    }
    final latest = payments.reduce(
      (a, b) => a.paidAt.isAfter(b.paidAt) ? a : b,
    );
    await _openPdfPreview(context, account, latest);
  }

  Widget _metric(
    BuildContext context,
    String label,
    String value, {
    bool emphasize = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            style: TextStyle(
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              fontSize: emphasize ? 17 : 15,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openPayment(BuildContext context, FeeAccountModel account) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => RecordPaymentSheet(
        account: account,
        studentId: widget.studentId,
        onSubmit: ({
          required double amount,
          required String method,
          String? reference,
          String? notes,
        }) async {
          final prov = context.read<FeesProvider>();
          final p = await prov.submitPayment(
            studentId: widget.studentId,
            feeAccountId: account.id,
            amount: amount,
            method: method,
            reference: reference,
            notes: notes,
          );
          if (!context.mounted) return;
          if (p != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('fees_module.payment_saved'.tr())),
            );
            _showInvoice(context, account, p);
          } else if (prov.paymentErrorKey != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(prov.paymentErrorKey!.tr())),
            );
          }
        },
      ),
    );
  }

  void _showInvoice(
    BuildContext context,
    FeeAccountModel account,
    FeePaymentModel payment,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('fees_module.invoice'.tr()),
        content: SizedBox(
          width: 400,
          child: FeeInvoiceView(account: account, payment: payment),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final bytes = await FeeInvoicePdfService.buildInvoicePdf(
                account: account,
                payment: payment,
              );
              if (!ctx.mounted) return;
              await FeeInvoicePdfService.previewPdf(bytes);
            },
            child: Text('fees_module.preview_pdf'.tr()),
          ),
          TextButton(
            onPressed: () async {
              final bytes = await FeeInvoicePdfService.buildInvoicePdf(
                account: account,
                payment: payment,
              );
              if (!ctx.mounted) return;
              await FeeInvoicePdfService.sharePdf(bytes);
            },
            child: Text('fees_module.share_pdf'.tr()),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('app.done'.tr()),
          ),
        ],
      ),
    );
  }
}
