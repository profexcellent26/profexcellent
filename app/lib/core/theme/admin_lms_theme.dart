import 'package:flutter/material.dart';

/// Palette et thème alignés sur Ready LMS (violet, cartes claires, tableaux).
abstract final class AdminLmsColors {
  static const Color primary = Color(0xFF7C3AED);
  static const Color primaryDark = Color(0xFF6D28D9);
  static const Color sidebarBg = Color(0xFFFFFFFF);
  static const Color contentBg = Color(0xFFF3F4F6);
  static const Color tableHeader = Color(0xFF7C3AED);
  static const Color tableHeaderText = Color(0xFFFFFFFF);
  static const Color outlineBorder = Color(0xFFD1D5DB);
  static const Color sectionLabel = Color(0xFF6B7280);
}

/// Applique le thème admin LMS à un sous-arbre (sans changer le reste de l’app).
ThemeData adminLmsThemeOverride(BuildContext context) {
  final base = Theme.of(context);
  final cs = base.colorScheme;
  return base.copyWith(
    colorScheme: cs.copyWith(
      primary: AdminLmsColors.primary,
      onPrimary: Colors.white,
      surface: AdminLmsColors.sidebarBg,
    ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: Colors.white,
      foregroundColor: cs.onSurface,
      elevation: 0.5,
      surfaceTintColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AdminLmsColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AdminLmsColors.primary.withValues(alpha: 0.4),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminLmsColors.primary,
        side: const BorderSide(color: AdminLmsColors.primary, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminLmsColors.outlineBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminLmsColors.outlineBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AdminLmsColors.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    navigationBarTheme: base.navigationBarTheme.copyWith(
      indicatorColor: AdminLmsColors.primary.withValues(alpha: 0.15),
    ),
  );
}

/// Fond de la zone de contenu principale (comme Ready LMS).
Widget adminLmsContentScaffold({required Widget child}) {
  return ColoredBox(
    color: AdminLmsColors.contentBg,
    child: child,
  );
}
