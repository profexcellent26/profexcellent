import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:profexcellent/features/admin/admin_v2/frais/models/frais_model.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

class AddFraisModal extends StatefulWidget {
  const AddFraisModal({super.key, this.initialFrais});

  final FraisModel? initialFrais;

  @override
  State<AddFraisModal> createState() => _AddFraisModalState();
}

class _AddFraisModalState extends State<AddFraisModal> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late FraisType _type;

  bool _saving = false;

  bool get _isEdit => widget.initialFrais != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialFrais?.name ?? '',
    );
    _amountController = TextEditingController(
      text: widget.initialFrais == null
          ? ''
          : _formatAmount(widget.initialFrais!.amount),
    );
    _type = widget.initialFrais?.type ?? FraisType.monthly;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  String _formatAmount(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
  }

  String get _schoolYearLabel {
    final now = DateTime.now();
    final start = now.month >= 9 ? now.year : now.year - 1;
    return '$start - ${start + 1}';
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final amount = double.tryParse(
      _amountController.text.trim().replaceAll(',', '.'),
    );
    if (amount == null || amount <= 0) return;

    setState(() => _saving = true);
    Navigator.pop<FraisDraft>(
      context,
      FraisDraft(
        name: _nameController.text.trim(),
        type: _type,
        amount: amount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenW = MediaQuery.sizeOf(context).width;
    final dialogMax = screenW > 760 ? 760.0 : screenW - 48;
    final dialogMin = dialogMax < 560 ? dialogMax : 560.0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 12,
      shadowColor: const Color(0x42000000),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: dialogMin,
          maxWidth: dialogMax,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        Text(
                          _isEdit
                              ? 'admin_ui.frais.dialog_edit_title'.tr()
                              : 'admin_ui.frais.dialog_add_title'.tr(),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF111827),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDBEAFE),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _schoolYearLabel,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF2563EB),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'close'.tr(),
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _CustomInputField(
                        controller: _nameController,
                        label: 'admin_ui.frais.field_name'.tr(),
                        hint: 'admin_ui.frais.field_name_hint'.tr(),
                        textInputAction: TextInputAction.next,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'admin_ui.frais.err_name_required'.tr();
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      _CustomDropdownField<FraisType>(
                        value: _type,
                        label: 'admin_ui.frais.field_type'.tr(),
                        items: [
                          for (final type in FraisType.values)
                            DropdownMenuItem<FraisType>(
                              value: type,
                              child: Text(type.label()),
                            ),
                        ],
                        onChanged: (value) {
                          if (value == null) return;
                          setState(() => _type = value);
                        },
                      ),
                      const SizedBox(height: 18),
                      _CustomInputField(
                        controller: _amountController,
                        label: 'admin_ui.frais.field_amount'.tr(),
                        hint: '0.00',
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'[0-9.,]'),
                          ),
                        ],
                        suffixText: 'MAD',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'admin_ui.frais.err_amount_required'.tr();
                          }
                          final parsed = double.tryParse(
                            value.trim().replaceAll(',', '.'),
                          );
                          if (parsed == null || parsed <= 0) {
                            return 'admin_ui.frais.err_amount_invalid'.tr();
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AdminUiColors.textPrimary,
                      side: const BorderSide(color: AdminUiColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                    child: Text('admin_ui.form.cancel'.tr()),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AdminUiColors.primary,
                      foregroundColor: const Color(0xFFFFFFFF),
                      elevation: 1,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                    ),
                    child: Text(
                      _isEdit
                          ? 'admin_ui.frais.submit_edit'.tr()
                          : 'admin_ui.frais.submit_add'.tr(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomDropdownField<T> extends StatelessWidget {
  const _CustomDropdownField({
    required this.value,
    required this.label,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  static const _borderRadius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      items: items,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: '$label *',
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: const OutlineInputBorder(borderRadius: _borderRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide:
              BorderSide(color: AdminUiColors.border.withValues(alpha: 0.9)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide: BorderSide(color: Color(0xFF1E3A5F), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF4B5563),
        ),
      ),
    );
  }
}

class _CustomInputField extends StatelessWidget {
  const _CustomInputField({
    required this.controller,
    required this.label,
    this.hint,
    this.suffixText,
    this.keyboardType,
    this.textInputAction,
    this.inputFormatters,
    this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? suffixText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;

  static const _borderRadius = BorderRadius.all(Radius.circular(10));

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      inputFormatters: inputFormatters,
      validator: validator,
      decoration: InputDecoration(
        labelText: '$label *',
        hintText: hint,
        suffixText: suffixText,
        filled: true,
        fillColor: const Color(0xFFF9FAFB),
        border: const OutlineInputBorder(borderRadius: _borderRadius),
        enabledBorder: OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide:
              BorderSide(color: AdminUiColors.border.withValues(alpha: 0.9)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: _borderRadius,
          borderSide: BorderSide(color: Color(0xFF1E3A5F), width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: Color(0xFF4B5563),
        ),
      ),
    );
  }
}
