import 'package:flutter/material.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';

/// Consistent page header for all teacher panel screens.
/// Shows title + optional action buttons, matching the admin panel's AdminPageHeader.
class ProfPageHeader extends StatelessWidget {
  const ProfPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.onRefresh,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: ProfUiSpacing.md),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: c.textPrimary,
                    height: 1.2,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 14,
                      color: c.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onRefresh != null) ...[
            const SizedBox(width: ProfUiSpacing.sm),
            OutlinedButton.icon(
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Actualiser'),
              style: OutlinedButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          ],
          ...actions.map((w) => Padding(
                padding:
                    const EdgeInsetsDirectional.only(start: ProfUiSpacing.sm),
                child: w,
              )),
        ],
      ),
    );
  }
}
