import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

class AdminBreadcrumbItem {
  const AdminBreadcrumbItem({
    this.labelKey = '',
    this.rawLabel,
    this.path,
  });

  /// Localization key (via `.tr()`). Leave empty when [rawLabel] is set.
  final String labelKey;

  /// Literal segment (e.g. student name), not passed through `.tr()`.
  final String? rawLabel;
  final String? path;
}

class AdminBreadcrumb extends StatelessWidget {
  const AdminBreadcrumb({super.key, required this.items});

  final List<AdminBreadcrumbItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AdminUiSpacing.sm,
      children: [
        Icon(Icons.home_outlined, size: 18, color: AdminUiColors.primary),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0)
            Text(
              'admin_ui.breadcrumb.sep'.tr(),
              style: theme.textTheme.bodySmall?.copyWith(
                color: AdminUiColors.textSecondary,
              ),
            ),
          _Crumb(item: items[i], isLast: i == items.length - 1),
        ],
      ],
    );
  }
}

class _Crumb extends StatelessWidget {
  const _Crumb({required this.item, required this.isLast});
  final AdminBreadcrumbItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color:
              isLast ? AdminUiColors.sidebarTextColor : AdminUiColors.primary,
          fontWeight: isLast ? FontWeight.w600 : FontWeight.w500,
        );
    final label =
        item.rawLabel ?? (item.labelKey.isEmpty ? '' : item.labelKey.tr());
    final text = Text(label, style: style);
    final path = item.path;
    if (path != null && !isLast) {
      return Material(
        color: const Color(0x00000000),
        child: InkWell(
          onTap: () => context.go(path),
          borderRadius: BorderRadius.circular(4),
          hoverColor: AdminUiColors.sidebarHoverBg,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: text,
          ),
        ),
      );
    }
    return text;
  }
}
