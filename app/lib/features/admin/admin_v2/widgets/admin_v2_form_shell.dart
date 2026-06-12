import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Inner width above which two-column [adminV2FormGrid2] layouts are used
/// (same breakpoint as the étudiant inscription form).
const double kAdminV2FormWideBreakpoint = 720;

/// Default content max width for admin v2 forms (étudiant, groupe, paiement, etc.).
const double kAdminV2FormMaxWidth = 1280;

/// Two-column field row: matches étudiant form spacing (16 / 12).
Widget adminV2FormGrid2({
  required bool wide,
  required Widget a,
  required Widget b,
}) {
  if (!wide) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        a,
        const SizedBox(height: 12),
        b,
      ],
    );
  }
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: a),
      const SizedBox(width: 16),
      Expanded(child: b),
    ],
  );
}

/// White bordered card used for admin v2 form pages (sections are built inside [builder]).
class AdminV2FormCard extends StatelessWidget {
  const AdminV2FormCard({
    super.key,
    required this.builder,
    this.wideBreakpoint = kAdminV2FormWideBreakpoint,
  });

  final Widget Function(BuildContext context, bool wide) builder;
  final double wideBreakpoint;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminUiColors.bgCard,
        borderRadius: BorderRadius.circular(AdminUiRadius.lg),
        border: Border.all(color: AdminUiColors.border),
        boxShadow: AdminUiShadows.card,
      ),
      padding: const EdgeInsets.all(AdminUiSpacing.xl),
      child: LayoutBuilder(
        builder: (context, c) {
          final wide = c.maxWidth > wideBreakpoint;
          return builder(context, wide);
        },
      ),
    );
  }
}
