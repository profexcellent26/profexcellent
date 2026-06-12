import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:profexcellent/features/admin/admin_v2/theme/admin_ui_theme.dart';

/// Maps formation [statut] (API + legacy) to SaaS pill labels for centre « cours ».
class CoursStatutBadge extends StatelessWidget {
  const CoursStatutBadge({super.key, required this.statut});

  final String statut;

  static String normalizeKey(String raw) {
    final s = raw.toLowerCase().trim();
    if (s == 'publie' || s == 'brouillon' || s == 'ouverte') return 'ouverte';
    if (s == 'archive' || s == 'terminee' || s == 'terminée') {
      return 'terminee';
    }
    if (s == 'annulee' || s == 'annulée') return 'annulee';
    return s.isEmpty ? 'ouverte' : s;
  }

  @override
  Widget build(BuildContext context) {
    final key = normalizeKey(statut);
    late Color bg;
    late Color fg;
    late String labelKey;
    switch (key) {
      case 'terminee':
        bg = const Color(0xFFF3F4F6);
        fg = const Color(0xFF4B5563);
        labelKey = 'admin_ui.cours.status_terminee';
        break;
      case 'annulee':
        bg = AdminUiColors.errorMuted;
        fg = const Color(0xFFB91C1C);
        labelKey = 'admin_ui.cours.status_annulee';
        break;
      case 'ouverte':
      default:
        bg = const Color(0xFFDBEAFE);
        fg = const Color(0xFF1D4ED8);
        labelKey = 'admin_ui.cours.status_ouverte';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        labelKey.tr(),
        style: TextStyle(
          color: fg,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
