import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Centers admin content with a max width (default 1280) on wide layouts.
class AdminMaxWidthBody extends StatelessWidget {
  const AdminMaxWidthBody({
    super.key,
    required this.child,
    this.maxWidth = 1280,
    this.padding = const EdgeInsets.only(
      bottom: AdminUiSpacing.lg,
      left: AdminUiSpacing.xs,
      right: AdminUiSpacing.xs,
    ),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
