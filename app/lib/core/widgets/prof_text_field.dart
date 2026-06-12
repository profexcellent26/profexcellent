import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

enum ProfTextFieldVariant { standard, password, search, multiline }

/// Text field with validation hook and variants.
class ProfTextField extends StatefulWidget {
  const ProfTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.variant = ProfTextFieldVariant.standard,
    this.prefix,
    this.suffix,
    this.validator,
    this.onChanged,
    this.maxLines = 1,
    this.keyboardType,
    this.textInputAction,
    this.enabled = true,
    this.autofocus = false,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final ProfTextFieldVariant variant;
  final Widget? prefix;
  final Widget? suffix;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final int maxLines;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool enabled;
  final bool autofocus;

  @override
  State<ProfTextField> createState() => _ProfTextFieldState();
}

class _ProfTextFieldState extends State<ProfTextField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    final isPassword = widget.variant == ProfTextFieldVariant.password;
    final isSearch = widget.variant == ProfTextFieldVariant.search;
    final isMulti = widget.variant == ProfTextFieldVariant.multiline;

    return TextFormField(
      controller: widget.controller,
      obscureText: isPassword && _obscure,
      validator: widget.validator,
      onChanged: widget.onChanged,
      maxLines: isMulti ? (widget.maxLines < 2 ? 4 : widget.maxLines) : 1,
      keyboardType: widget.keyboardType ??
          (isMulti
              ? TextInputType.multiline
              : isSearch
                  ? TextInputType.text
                  : TextInputType.text),
      textInputAction: widget.textInputAction ??
          (isMulti ? TextInputAction.newline : TextInputAction.next),
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      style: AppTextStyles.forLocale(
        context,
        color: Theme.of(context).colorScheme.onSurface,
        size: 14,
        weight: FontWeight.w400,
      ),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hint,
        prefixIcon: isSearch
            ? const Icon(Icons.search, color: AppColors.primary)
            : widget.prefix,
        suffixIcon: isPassword
            ? IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : widget.suffix,
      ),
    );
  }
}
