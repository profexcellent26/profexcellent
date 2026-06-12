import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/inventory/data/models/stock_item_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class StockItemFormScreen extends StatefulWidget {
  const StockItemFormScreen({super.key, this.item});
  final StockItemModel? item;

  @override
  State<StockItemFormScreen> createState() => _StockItemFormScreenState();
}

class _StockItemFormScreenState extends State<StockItemFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _minCtrl = TextEditingController();
  final _reorderCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _shelfCtrl = TextEditingController();

  String? _categoryId;
  String _unit = 'piece';

  static const _units = ['piece', 'box', 'ream', 'litre', 'kg', 'other'];

  @override
  void initState() {
    super.initState();
    final s = widget.item;
    if (s != null) {
      _nameCtrl.text = s.name;
      _descCtrl.text = s.description ?? '';
      _qtyCtrl.text = s.currentQuantity.toStringAsFixed(0);
      _minCtrl.text = s.minimumQuantity.toStringAsFixed(0);
      _reorderCtrl.text = s.reorderQuantity.toStringAsFixed(0);
      _priceCtrl.text = s.unitPrice?.toString() ?? '';
      _supplierCtrl.text = s.supplier ?? '';
      _shelfCtrl.text = s.locationShelf ?? '';
      _categoryId = s.categoryId;
      _unit = s.unit;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _qtyCtrl.dispose();
    _minCtrl.dispose();
    _reorderCtrl.dispose();
    _priceCtrl.dispose();
    _supplierCtrl.dispose();
    _shelfCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prov = context.read<InventoryProvider>();
    final body = {
      'name': _nameCtrl.text.trim(),
      if (_categoryId != null) 'category_id': _categoryId,
      if (_descCtrl.text.isNotEmpty) 'description': _descCtrl.text.trim(),
      'unit': _unit,
      'current_quantity': double.tryParse(_qtyCtrl.text) ?? 0,
      'minimum_quantity': double.tryParse(_minCtrl.text) ?? 0,
      'reorder_quantity': double.tryParse(_reorderCtrl.text) ?? 0,
      if (_priceCtrl.text.isNotEmpty)
        'unit_price': double.tryParse(_priceCtrl.text),
      if (_supplierCtrl.text.isNotEmpty) 'supplier': _supplierCtrl.text.trim(),
      if (_shelfCtrl.text.isNotEmpty)
        'location_shelf': _shelfCtrl.text.trim(),
    };

    bool ok;
    if (widget.item == null) {
      ok = await prov.createStockItem(body);
    } else {
      ok = await prov.updateStockItem(widget.item!.id, body);
    }

    if (ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.success, message: 'app.saved'.tr());
      context.pop();
    } else if (!ok && mounted) {
      ProfSnackbar.show(context, variant: ProfSnackbarVariant.error, message: prov.error ?? 'app.error.generic'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<InventoryProvider>();
    final isEdit = widget.item != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'stock.edit'.tr() : 'stock.add'.tr()),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.huge),
          children: [
            ProfCard(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('stock.title'.tr(),
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 14,
                            weight: FontWeight.w600)),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _nameCtrl,
                      label: 'stock.item_code'.tr(),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'app.required'.tr() : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _CategoryDropdown(
                      categories: prov.categories,
                      selected: _categoryId,
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DropdownButtonFormField<String>(
                      value: _unit,
                      decoration: InputDecoration(
                        labelText: 'stock.unit.piece'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                      items: _units
                          .map((u) => DropdownMenuItem(
                              value: u,
                              child: Text('stock.unit.$u'.tr())))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _unit = v);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('stock.quantity_current'.tr(),
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 14,
                            weight: FontWeight.w600)),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _qtyCtrl,
                      label: 'stock.quantity_current'.tr(),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _minCtrl,
                      label: 'stock.quantity_minimum'.tr(),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _reorderCtrl,
                      label: 'stock.quantity_reorder'.tr(),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ProfCard(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('stock.unit_price'.tr(),
                        style: AppTextStyles.forLocale(context,
                            color: Theme.of(context).colorScheme.onSurface,
                            size: 14,
                            weight: FontWeight.w600)),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _priceCtrl,
                      label: 'stock.unit_price'.tr(),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                        controller: _supplierCtrl,
                        label: 'assets.supplier'.tr()),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                        controller: _shelfCtrl, label: 'stock.shelf'.tr()),
                    const SizedBox(height: AppSpacing.sm),
                    ProfTextField(
                      controller: _descCtrl,
                      label: 'assets.title'.tr(),
                      maxLines: 3,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          child: ElevatedButton(
            onPressed: prov.isSaving ? null : _save,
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
                : Text(isEdit ? 'stock.edit'.tr() : 'stock.add'.tr()),
          ),
        ),
      ),
    );
  }
}

class _CategoryDropdown extends StatelessWidget {
  const _CategoryDropdown({
    required this.categories,
    required this.selected,
    required this.onChanged,
  });
  final List categories;
  final String? selected;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: selected,
      decoration: InputDecoration(
        labelText: 'assets.title'.tr(),
        border: const OutlineInputBorder(),
      ),
      items: [
        DropdownMenuItem(value: null, child: Text('app.all'.tr())),
        ...categories.map<DropdownMenuItem<String>>(
          (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
        ),
      ],
      onChanged: onChanged,
    );
  }
}
