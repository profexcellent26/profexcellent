import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/features/shared/fees/data/models/fee_account_model.dart';

class RecordPaymentSheet extends StatefulWidget {
  const RecordPaymentSheet({
    super.key,
    required this.account,
    required this.studentId,
    required this.onSubmit,
  });

  final FeeAccountModel account;
  final String studentId;
  final Future<void> Function({
    required double amount,
    required String method,
    String? reference,
    String? notes,
  }) onSubmit;

  @override
  State<RecordPaymentSheet> createState() => _RecordPaymentSheetState();
}

class _RecordPaymentSheetState extends State<RecordPaymentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  String _method = 'cash';
  bool _sending = false;

  static const _epsilon = 0.009;

  double get _maxPayable => widget.account.balance;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final cur = widget.account.currency ?? 'MAD';
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'fees_module.record_payment'.tr(),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 18,
                    weight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'fees_module.remaining_balance'.tr(
                    namedArgs: {
                      'amount': _maxPayable.toStringAsFixed(2),
                      'currency': cur,
                    },
                  ),
                  style: AppTextStyles.forLocale(
                    context,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.7),
                    size: 14,
                    weight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'fees_module.amount'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'fees_module.amount_required'.tr();
                    }
                    final n = double.tryParse(v.replaceAll(',', '.'));
                    if (n == null || n <= 0) {
                      return 'fees_module.amount_invalid'.tr();
                    }
                    if (n > _maxPayable + _epsilon) {
                      return 'fees_module.amount_over_max'.tr();
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use — controlled selection until DropdownMenu migration
                  value: _method,
                  decoration: InputDecoration(
                    labelText: 'fees_module.method'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'cash',
                      child: Text('fees_module.payment_methods.cash'.tr()),
                    ),
                    DropdownMenuItem(
                      value: 'card',
                      child: Text('fees_module.payment_methods.card'.tr()),
                    ),
                    DropdownMenuItem(
                      value: 'bank_transfer',
                      child: Text(
                        'fees_module.payment_methods.bank_transfer'.tr(),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _method = v ?? 'cash'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _refCtrl,
                  decoration: InputDecoration(
                    labelText: 'fees_module.reference'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'fees_module.notes'.tr(),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: (_sending || _maxPayable <= 0)
                      ? null
                      : () async {
                          if (!_formKey.currentState!.validate()) return;
                          setState(() => _sending = true);
                          try {
                            final amt = double.parse(
                              _amountCtrl.text.replaceAll(',', '.'),
                            );
                            await widget.onSubmit(
                              amount: amt,
                              method: _method,
                              reference: _refCtrl.text.trim().isEmpty
                                  ? null
                                  : _refCtrl.text.trim(),
                              notes: _notesCtrl.text.trim().isEmpty
                                  ? null
                                  : _notesCtrl.text.trim(),
                            );
                            if (context.mounted) Navigator.of(context).pop();
                          } finally {
                            if (mounted) setState(() => _sending = false);
                          }
                        },
                  child: _sending
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('app.confirm'.tr()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
