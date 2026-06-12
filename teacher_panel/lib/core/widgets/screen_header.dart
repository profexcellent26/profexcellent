import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Page header with a title on the left and a list of trailing actions
/// (dropdowns, buttons, …). Reflows to a stacked layout below `breakpoint`
/// so dropdown rows never overflow narrow viewports.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    this.breakpoint = 1080,
    this.actionSpacing = 12,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final double breakpoint;
  final double actionSpacing;

  @override
  Widget build(BuildContext context) {
    final titleColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: AppTextStyles.hero(context),
          overflow: TextOverflow.ellipsis,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!,
            style: AppTextStyles.small(context),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (actions.isEmpty) return titleColumn;

        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: titleColumn),
              Wrap(
                spacing: actionSpacing,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: actions,
              ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            titleColumn,
            const SizedBox(height: 12),
            Wrap(
              spacing: actionSpacing,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        );
      },
    );
  }
}
