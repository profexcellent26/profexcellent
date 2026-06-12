import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class StockTransactionScreen extends StatefulWidget {
  const StockTransactionScreen({
    super.key,
    required this.itemId,
    this.initialType,
  });
  final String itemId;
  final String? initialType;

  @override
  State<StockTransactionScreen> createState() =>
      _StockTransactionScreenState();
}

class _StockTransactionScreenState extends State<StockTransactionScreen> {
  String _type = 'in';
  final _qtyCtrl = TextEditingController();
  final _reasonCtrl = TextEditingController();
  final _refCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.initialType != null) _type = widget.initialType!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<InventoryProvider>().loadStockById(widget.itemId);
    });
    _qtyCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _reasonCtrl.dispose();
    _refCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _currentQty =>
      context.read<InventoryProvider>().selectedStockItem?.currentQuantity ??
      0;

  double get _projectedQty {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    switch (_type) {
      case 'in':
      case 'return':
        return _currentQty + qty;
      case 'out':
        return _currentQty - qty;
      case 'adjustment':
        return qty;
      default:
        return _currentQty;
    }
  }

  bool get _isValid {
    final qty = double.tryParse(_qtyCtrl.text) ?? 0;
    if (qty <= 0) return false;
    if (_type == 'out' && _projectedQty < 0) return false;
    if (_reasonCtrl.text.trim().isEmpty) return false;
    return true;
  }

  Future<void> _submit() async {
    if (!_isValid) return;
    final fmt = DateFormat('yyyy-MM-dd');
    final prov = context.read<InventoryProvider>();
    final ok = await prov.recordTransaction(widget.itemId, {
      'type': _type,
      'quantity': double.parse(_qtyCtrl.text),
      'reason': _reasonCtrl.text.trim(),
      if (_refCtrl.text.isNotEmpty) 'reference_number': _refCtrl.text.trim(),
      if (_notesCtrl.text.isNotEmpty) 'notes': _notesCtrl.text.trim(),
      'transaction_date': fmt.format(_date),
    });
    if (ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.success,
          message: 'stock.transaction.success'.tr());
      context.pop();
    } else if (!ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.error, message: prov.error ?? 'app.error.generic'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final item = prov.selectedStockItem;
    final fmt = DateFormat('dd/MM/yyyy');

    final projected = _projectedQty;
    final minQty = item?.minimumQuantity ?? 0;
    final showWarning =
        projected < minQty && projected >= 0 && _qtyCtrl.text.isNotEmpty;
    final showError = projected < 0 && _qtyCtrl.text.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text('stock.transaction.title'.tr()),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.huge),
        children: [
          if (item != null)
            ProfCard(
              child: ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: const Icon(Icons.inventory_2_outlined,
                      color: AppColors.primary),
                ),
                title: Text(item.name,
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 14,
                        weight: FontWeight.w600)),
                subtitle: Text(
                    '${item.currentQuantity.toStringAsFixed(0)} ${item.unit}',
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withOpacity(0.5),
                        size: 12,
                  weight: FontWeight.w400)),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: 'in',
                  label: Text('stock.transaction.in'.tr()),
                  icon: const Icon(Icons.add)),
              ButtonSegment(
                  value: 'out',
                  label: Text('stock.transaction.out'.tr()),
                  icon: const Icon(Icons.remove)),
              ButtonSegment(
                  value: 'adjustment',
                  label: Text('stock.transaction.adjustment'.tr()),
                  icon: const Icon(Icons.sync)),
              ButtonSegment(
                  value: 'return',
                  label: Text('stock.transaction.return'.tr()),
                  icon: const Icon(Icons.undo)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _qtyCtrl,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'stock.quantity_current'.tr(),
              border: const OutlineInputBorder(),
              suffixText: item?.unit,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_qtyCtrl.text.isNotEmpty) ...[
            ProfCard(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _PreviewRow(
                      label: 'stock.quantity_current'.tr(),
                      value: '${item?.currentQuantity.toStringAsFixed(0)} ${item?.unit ?? ''}',
                      color:
                          Theme.of(context).colorScheme.onSurface,
                    ),
                    _PreviewRow(
                      label: 'stock.transaction.quantity_after'.tr(),
                      value: '${projected.toStringAsFixed(0)} ${item?.unit ?? ''}',
                      color: showError
                          ? AppColors.error
                          : showWarning
                              ? AppColors.warning
                              : AppColors.success,
                    ),
                    if (showWarning)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: AppSpacing.xs),
                        child: Row(
                          children: [
                            const Icon(Icons.warning_amber_outlined,
                                color: AppColors.warning, size: 14),
                            const SizedBox(width: 4),
                            Text('stock.transaction.warning_below_min'.tr(),
                                style: const TextStyle(
                                    color: AppColors.warning,
                                    fontSize: 12)),
                          ],
                        ),
                      ),
                    if (showError)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: AppSpacing.xs),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: AppColors.error, size: 14),
                            const SizedBox(width: 4),
                            Text('stock.transaction.error_negative'.tr(),
                                style: const TextStyle(
                                    color: AppColors.error, fontSize: 12)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          TextField(
            controller: _reasonCtrl,
            decoration: InputDecoration(
              labelText: 'stock.transaction.reason'.tr(),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _refCtrl,
            decoration: InputDecoration(
              labelText: 'stock.transaction.reference'.tr(),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: _notesCtrl,
            decoration: InputDecoration(
              labelText: 'app.notes'.tr(),
              border: const OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: AppSpacing.sm),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('app.date'.tr(),
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 13,
                  weight: FontWeight.w400)),
            trailing: Text(fmt.format(_date),
                style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: ElevatedButton(
            onPressed: (_isValid && !prov.isSaving && !showError)
                ? _submit
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
            ),
            child: prov.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2),
                  )
                : Text('app.confirm'.tr()),
          ),
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow(
      {required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: AppTextStyles.forLocale(context,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withOpacity(0.5),
                  size: 12,
                  weight: FontWeight.w400)),
          Text(value,
              style: AppTextStyles.forLocale(context,
                  color: color, size: 14, weight: FontWeight.w700)),
        ],
      ),
    );
  }
}
