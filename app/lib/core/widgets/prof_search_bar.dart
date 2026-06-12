import 'package:flutter/material.dart';
import 'package:profexcellent/core/constants/app_constants.dart';

/// Search field with clear and optional filter action.
class ProfSearchBar extends StatefulWidget {
  const ProfSearchBar({
    super.key,
    required this.hint,
    this.controller,
    this.onChanged,
    this.onSearch,
    this.onFilterTap,
    this.showFilter = false,
  });

  final String hint;
  final TextEditingController? controller;
  final void Function(String)? onChanged;
  final void Function(String)? onSearch;
  final VoidCallback? onFilterTap;
  final bool showFilter;

  @override
  State<ProfSearchBar> createState() => _ProfSearchBarState();
}

class _ProfSearchBarState extends State<ProfSearchBar> {
  late final TextEditingController _internal;
  TextEditingController get _effective => widget.controller ?? _internal;

  @override
  void initState() {
    super.initState();
    _internal = TextEditingController();
    _effective.addListener(_onText);
  }

  void _onText() => setState(() {});

  @override
  void dispose() {
    _effective.removeListener(_onText);
    if (widget.controller == null) {
      _internal.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _effective,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSearch,
            textInputAction: TextInputAction.search,
            style: AppTextStyles.forLocale(
              context,
              color: scheme.onSurface,
              size: 14,
              weight: FontWeight.w400,
            ),
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: const Icon(Icons.search, color: AppColors.primary),
              suffixIcon: _effective.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _effective.clear();
                        widget.onChanged?.call('');
                        widget.onSearch?.call('');
                      },
                    )
                  : null,
            ),
          ),
        ),
        if (widget.showFilter && widget.onFilterTap != null) ...[
          const SizedBox(width: AppSpacing.xs),
          IconButton.filledTonal(
            onPressed: widget.onFilterTap,
            icon: const Icon(Icons.tune_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              foregroundColor: AppColors.primary,
            ),
          ),
        ],
      ],
    );
  }
}
