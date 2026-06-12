import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/shell/admin_shell_chrome.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';
import 'package:profexcellent/features/admin/admin_v2/widgets/admin_breadcrumb.dart';

/// En-tête de page type EduSchoolConnect : icône + titre + fil d’Ariane à gauche, actions à droite.
class AdminPageTitle extends StatelessWidget {
  const AdminPageTitle({
    super.key,
    required this.icon,
    required this.titleKey,
    required this.breadcrumbs,
    required this.actions,
  });

  final IconData icon;
  final String titleKey;
  final List<AdminBreadcrumbItem> breadcrumbs;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final inShell = AdminShellChrome.maybeOf(context) != null;
    if (inShell) {
      if (actions.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AdminUiLayout.pageGutter,
          8,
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
        8,
        AdminUiLayout.pageGutter,
        12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(icon, size: 26, color: AdminUiColors.textPrimary),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        titleKey.tr(),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AdminUiColors.textPrimary,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                AdminBreadcrumb(items: breadcrumbs),
              ],
            ),
          ),
          if (actions.isNotEmpty)
            Flexible(
              flex: 0,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: actions,
              ),
            ),
        ],
      ),
    );
  }
}
