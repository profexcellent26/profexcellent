import 'package:flutter/material.dart';
import 'package:profexcellent/features/teacher/prof_v2/theme/prof_ui_theme.dart';

/// KPI stat card used on the dashboard — mirrors admin_v2's _KpiStatCard.
class ProfStatCard extends StatelessWidget {
  const ProfStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    this.valueColor,
    this.hint,
    this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color? valueColor;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    final effectiveValueColor = valueColor ?? c.textPrimary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: c.cardBg,
          borderRadius: BorderRadius.circular(ProfUiRadius.lg),
          border: Border.all(color: c.borderColor),
          boxShadow: ProfUiShadows.card,
        ),
        padding: const EdgeInsets.all(ProfUiSpacing.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(ProfUiRadius.sm),
              ),
              child: Icon(icon, color: const Color(0xFFFFFFFF), size: 26),
            ),
            const SizedBox(width: ProfUiSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    label,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      begin: 0,
                      end: double.tryParse(
                              value.replaceAll(RegExp(r'[^0-9.]'), '')) ??
                          0,
                    ),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) {
                      final hasDecimal = value.contains('.');
                      final formatted = hasDecimal
                          ? v.toStringAsFixed(0)
                          : v.toInt().toString();
                      return Text(
                        value.contains(RegExp(r'[A-Za-z]'))
                            ? value
                            : formatted,
                        textAlign: TextAlign.end,
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: effectiveValueColor,
                          height: 1.1,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      );
                    },
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      hint!,
                      textAlign: TextAlign.end,
                      style: TextStyle(
                        fontSize: 12,
                        color: c.textSecondary,
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// White card container used across teacher panel screens.
class ProfWhiteCard extends StatelessWidget {
  const ProfWhiteCard({super.key, required this.child, this.padding});
  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final c = ProfUiColors.of(context);
    return Container(
      padding: padding ?? const EdgeInsets.all(ProfUiSpacing.md),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: BorderRadius.circular(ProfUiRadius.lg),
        border: Border.all(color: c.borderColor),
        boxShadow: ProfUiShadows.card,
      ),
      child: child,
    );
  }
}

/// Section header within a page.
class ProfSectionHeader extends StatelessWidget {
  const ProfSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.trailing,
  });
  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (icon != null) ...[
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ProfUiColors.primaryLight,
              borderRadius: BorderRadius.circular(ProfUiRadius.md),
            ),
            child: Icon(icon, color: ProfUiColors.primary, size: 20),
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: ProfUiColors.textPrimary,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Status badge used in rapports and other lists.
class ProfStatusBadge extends StatelessWidget {
  const ProfStatusBadge({super.key, required this.status});
  final String status;

  static const _map = <String, _BadgeStyle>{
    'effectuée': _BadgeStyle(Color(0xFF065F46), Color(0xFFD1FAE5)),
    'satisfait': _BadgeStyle(Color(0xFF1D4ED8), Color(0xFFDBEAFE)),
    'payé': _BadgeStyle(Color(0xFF7C3AED), Color(0xFFEDE9FE)),
    'validé': _BadgeStyle(Color(0xFF0F766E), Color(0xFFCCFBF1)),
    'en_attente': _BadgeStyle(Color(0xFF92400E), Color(0xFFFEF3C7)),
    'absent': _BadgeStyle(Color(0xFF991B1B), Color(0xFFFEE2E2)),
    'présent': _BadgeStyle(Color(0xFF065F46), Color(0xFFD1FAE5)),
  };

  @override
  Widget build(BuildContext context) {
    final style = _map[status.toLowerCase()] ??
        const _BadgeStyle(Color(0xFF374151), Color(0xFFF3F4F6));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        _label(status),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: style.text,
        ),
      ),
    );
  }

  String _label(String s) {
    if (s.isEmpty) return '—';
    return s[0].toUpperCase() + s.substring(1).toLowerCase();
  }
}

class _BadgeStyle {
  const _BadgeStyle(this.text, this.bg);
  final Color text;
  final Color bg;
}
