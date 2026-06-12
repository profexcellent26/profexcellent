import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Carte blanche type liste ESC : titre + tableau scrollable.
class ReferentielTableCard extends StatelessWidget {
  const ReferentielTableCard({
    super.key,
    required this.titleKey,
    required this.leadingIcon,
    required this.child,
  });

  final String titleKey;
  final IconData leadingIcon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 0,
      color: AdminUiColors.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        side: const BorderSide(color: AdminUiColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Icon(
                  leadingIcon,
                  size: 22,
                  color: AdminUiColors.primary,
                ),
                const SizedBox(width: 10),
                Text(
                  titleKey.tr(),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AdminUiColors.textPrimary,
                      ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}
