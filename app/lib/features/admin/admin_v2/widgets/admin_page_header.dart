import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_shell_chrome.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';

class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.titleKey,
    this.breadcrumb = const [],
    this.showRefresh = true,
    this.onRefresh,
    this.actions = const [],
  });

  final String titleKey;

  /// Kept for API compatibility; breadcrumbs are no longer shown in the UI.
  final List<AdminBreadcrumbItem> breadcrumb;
  final bool showRefresh;
  final Future<void> Function()? onRefresh;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final inShell = AdminShellChrome.maybeOf(context) != null;
    if (inShell) {
      if (actions.isEmpty) {
        return const SizedBox.shrink();
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AdminUiLayout.pageGutter,
          10,
          AdminUiLayout.pageGutter,
          12,
        ),
        child: Align(
          alignment: AlignmentDirectional.centerEnd,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: actions,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AdminUiLayout.pageGutter,
        16,
        AdminUiLayout.pageGutter,
        12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              if (showRefresh)
                OutlinedButton.icon(
                  onPressed: onRefresh == null
                      ? null
                      : () async {
                          await onRefresh!();
                        },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AdminUiColors.textPrimary,
                    side: const BorderSide(color: AdminUiColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: Text(
                    'admin_ui.refresh'.tr(),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ...actions,
            ],
          ),
          const SizedBox(height: 10),
          Text(
            titleKey.tr(),
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 22,
                  letterSpacing: -0.35,
                  height: 1.2,
                  color: AdminUiColors.textPrimary,
                ),
          ),
        ],
      ),
    );
  }
}
