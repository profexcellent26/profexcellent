import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_payment_model.dart';

/// Simple invoice / receipt layout (print-friendly).
class FeeInvoiceView extends StatelessWidget {
  const FeeInvoiceView({
    super.key,
    required this.account,
    required this.payment,
  });

  final FeeAccountModel account;
  final FeePaymentModel payment;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dateStr = DateFormat.yMMMd(context.locale.toString())
        .format(payment.paidAt);
    final currency = account.currency ?? 'MAD';
    return SingleChildScrollView(
      child: ProfCard(
        variant: ProfCardVariant.bordered,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'fees_module.invoice'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.forLocale(
                context,
                color: scheme.onSurface,
                size: 20,
                weight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (payment.receiptNumber != null)
              Text(
                '${'fees_module.receipt_no'.tr()}: ${payment.receiptNumber}',
                textAlign: TextAlign.center,
                style: AppTextStyles.forLocale(
                  context,
                  color: scheme.onSurface.withValues(alpha: 0.75),
                  size: 13,
                  weight: FontWeight.w400,
                ),
              ),
            const Divider(height: AppSpacing.lg),
            _row('fees_module.student'.tr(), account.studentName),
            _row('fees_module.date'.tr(), dateStr),
            _row('fees_module.method'.tr(), payment.method),
            if (payment.reference != null && payment.reference!.isNotEmpty)
              _row('fees_module.reference'.tr(), payment.reference!),
            const Divider(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'fees_module.amount'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface,
                    size: 15,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${payment.amount.toStringAsFixed(2)} $currency',
                  style: AppTextStyles.forLocale(
                    context,
                    color: scheme.onSurface,
                    size: 18,
                    weight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              k,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(v, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
