import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_card.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/core/widgets/prof_text_field.dart';
import 'package:profexcellent/features/shared/inventory/data/models/asset_model.dart';
import 'package:profexcellent/features/shared/inventory/providers/inventory_provider.dart';

class AssetFormScreen extends StatefulWidget {
  const AssetFormScreen({super.key, this.asset});
  final AssetModel? asset;

  @override
  State<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends State<AssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _serialCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _roomCtrl = TextEditingController();
  final _buildingCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _valueCtrl = TextEditingController();
  final _photoCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  String? _categoryId;
  String _condition = 'good';
  String _status = 'available';
  DateTime? _purchaseDate;
  DateTime? _warrantyDate;

  static const _conditions = [
    'excellent', 'good', 'fair', 'needs_repair', 'damaged', 'disposed'
  ];
  static const _statuses = [
    'available', 'in_use', 'under_maintenance', 'disposed'
  ];

  @override
  void initState() {
    super.initState();
    final a = widget.asset;
    if (a != null) {
      _nameCtrl.text = a.name;
      _brandCtrl.text = a.brand ?? '';
      _modelCtrl.text = a.model ?? '';
      _serialCtrl.text = a.serialNumber ?? '';
      _supplierCtrl.text = a.supplier ?? '';
      _roomCtrl.text = a.locationRoom ?? '';
      _buildingCtrl.text = a.locationBuilding ?? '';
      _priceCtrl.text = a.purchasePrice?.toString() ?? '';
      _valueCtrl.text = a.currentValue?.toString() ?? '';
      _photoCtrl.text = a.photoUrl ?? '';
      _descCtrl.text = a.description ?? '';
      _categoryId = a.categoryId;
      _condition = a.condition;
      _status = a.status;
      _purchaseDate = a.purchaseDate;
      _warrantyDate = a.warrantyExpiresAt;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _brandCtrl.dispose();
    _modelCtrl.dispose();
    _serialCtrl.dispose();
    _supplierCtrl.dispose();
    _roomCtrl.dispose();
    _buildingCtrl.dispose();
    _priceCtrl.dispose();
    _valueCtrl.dispose();
    _photoCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final prov = context.read<InventoryProvider>();
    final fmt = DateFormat('yyyy-MM-dd');
    final body = {
      'name': _nameCtrl.text.trim(),
      if (_categoryId != null) 'category_id': _categoryId,
      if (_brandCtrl.text.isNotEmpty) 'brand': _brandCtrl.text.trim(),
      if (_modelCtrl.text.isNotEmpty) 'model': _modelCtrl.text.trim(),
      if (_serialCtrl.text.isNotEmpty)
        'serial_number': _serialCtrl.text.trim(),
      if (_supplierCtrl.text.isNotEmpty)
        'supplier': _supplierCtrl.text.trim(),
      if (_roomCtrl.text.isNotEmpty)
        'location_room': _roomCtrl.text.trim(),
      if (_buildingCtrl.text.isNotEmpty)
        'location_building': _buildingCtrl.text.trim(),
      if (_priceCtrl.text.isNotEmpty)
        'purchase_price': double.tryParse(_priceCtrl.text),
      if (_valueCtrl.text.isNotEmpty)
        'current_value': double.tryParse(_valueCtrl.text),
      if (_photoCtrl.text.isNotEmpty)
        'photo_url': _photoCtrl.text.trim(),
      if (_descCtrl.text.isNotEmpty)
        'description': _descCtrl.text.trim(),
      'condition': _condition,
      'status': _status,
      if (_purchaseDate != null)
        'purchase_date': fmt.format(_purchaseDate!),
      if (_warrantyDate != null)
        'warranty_expires_at': fmt.format(_warrantyDate!),
    };

    bool ok;
    if (widget.asset == null) {
      ok = await prov.createAsset(body);
    } else {
      ok = await prov.updateAsset(widget.asset!.id, body);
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
    final isEdit = widget.asset != null;
    final fmt = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'assets.edit'.tr() : 'assets.add'.tr()),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.huge),
          children: [
            _Section(title: 'assets.title'.tr(), children: [
              ProfTextField(
                controller: _nameCtrl,
                label: 'assets.title'.tr(),
                validator: (v) => v == null || v.isEmpty
                    ? 'app.required'.tr()
                    : null,
              ),
              const SizedBox(height: AppSpacing.sm),
              _CategoryDropdown(
                categories: prov.categories,
                selected: _categoryId,
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ]),
            const SizedBox(height: AppSpacing.md),
            _Section(
              title: 'assets.serial'.tr(),
              children: [
                ProfTextField(
                    controller: _brandCtrl, label: 'assets.brand'.tr()),
                const SizedBox(height: AppSpacing.sm),
                ProfTextField(
                    controller: _modelCtrl, label: 'assets.model'.tr()),
                const SizedBox(height: AppSpacing.sm),
                ProfTextField(
                    controller: _serialCtrl, label: 'assets.serial'.tr()),
                const SizedBox(height: AppSpacing.sm),
                ProfTextField(
                    controller: _supplierCtrl,
                    label: 'assets.supplier'.tr()),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _Section(title: 'assets.location'.tr(), children: [
              ProfTextField(
                  controller: _roomCtrl,
                  label: 'assets.location.room'.tr()),
              const SizedBox(height: AppSpacing.sm),
              ProfTextField(
                  controller: _buildingCtrl,
                  label: 'assets.location.building'.tr()),
            ]),
            const SizedBox(height: AppSpacing.md),
            _Section(title: 'assets.purchase_price'.tr(), children: [
              ProfTextField(
                controller: _priceCtrl,
                label: 'assets.purchase_price'.tr(),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.sm),
              ProfTextField(
                controller: _valueCtrl,
                label: 'assets.current_value'.tr(),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('assets.purchase_date'.tr(),
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 13,
                  weight: FontWeight.w400)),
                trailing: Text(
                  _purchaseDate != null
                      ? fmt.format(_purchaseDate!)
                      : 'app.pick_date'.tr(),
                  style: TextStyle(
                      color: _purchaseDate != null
                          ? AppColors.primary
                          : Colors.grey,
                      fontSize: 13),
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _purchaseDate ?? DateTime.now(),
                    firstDate: DateTime(2000),
                    lastDate: DateTime.now(),
                  );
                  if (d != null) setState(() => _purchaseDate = d);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('assets.warranty'.tr(),
                    style: AppTextStyles.forLocale(context,
                        color: Theme.of(context).colorScheme.onSurface,
                        size: 13,
                  weight: FontWeight.w400)),
                trailing: Text(
                  _warrantyDate != null
                      ? fmt.format(_warrantyDate!)
                      : 'app.pick_date'.tr(),
                  style: TextStyle(
                      color: _warrantyDate != null
                          ? AppColors.primary
                          : Colors.grey,
                      fontSize: 13),
                ),
                onTap: () async {
                  final d = await showDatePicker(
                    context: context,
                    initialDate:
                        _warrantyDate ?? DateTime.now().add(const Duration(days: 365)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (d != null) setState(() => _warrantyDate = d);
                },
              ),
            ]),
            const SizedBox(height: AppSpacing.md),
            _Section(title: 'assets.condition.excellent'.tr(), children: [
              _SegmentedRow(
                options: _conditions,
                selected: _condition,
                labelBuilder: (c) => 'assets.condition.$c'.tr(),
                onChanged: (v) => setState(() => _condition = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              _SegmentedRow(
                options: _statuses,
                selected: _status,
                labelBuilder: (s) => 'assets.status.$s'.tr(),
                onChanged: (v) => setState(() => _status = v),
              ),
              const SizedBox(height: AppSpacing.sm),
              ProfTextField(
                  controller: _photoCtrl, label: 'assets.supplier'.tr()),
              const SizedBox(height: AppSpacing.sm),
              ProfTextField(
                controller: _descCtrl,
                label: 'assets.title'.tr(),
                maxLines: 3,
              ),
            ]),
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
                : Text(isEdit ? 'assets.edit'.tr() : 'assets.add'.tr()),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ProfCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: AppTextStyles.forLocale(context,
                    color: Theme.of(context).colorScheme.onSurface,
                    size: 14,
                    weight: FontWeight.w600)),
            const SizedBox(height: AppSpacing.sm),
            ...children,
          ],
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

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.options,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });
  final List<String> options;
  final String selected;
  final String Function(String) labelBuilder;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((o) {
          final isSelected = selected == o;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: ChoiceChip(
              label: Text(labelBuilder(o),
                  style: TextStyle(
                      fontSize: 11,
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface)),
              selected: isSelected,
              onSelected: (_) => onChanged(o),
              selectedColor: AppColors.primary,
              backgroundColor:
                  Theme.of(context).colorScheme.surface,
            ),
          );
        }).toList(),
      ),
    );
  }
}
