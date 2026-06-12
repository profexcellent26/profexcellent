import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';

/// Borders / radii / shadows used across the panel.
abstract final class AppDecorations {
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(12));
  static const BorderRadius controlRadius = BorderRadius.all(Radius.circular(8));

  static Border get borderThin => Border.all(color: AppColors.border, width: 1);

  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x0F000000),
      blurRadius: 3,
      offset: Offset(0, 1),
    ),
  ];

  static BoxDecoration card({Color? color}) => BoxDecoration(
        color: color ?? AppColors.surface,
        borderRadius: cardRadius,
        border: borderThin,
        boxShadow: cardShadow,
      );
}

ThemeData buildTeacherTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: AppColors.background,
    canvasColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerHighest: AppColors.background,
      outline: AppColors.border,
      error: AppColors.dangerFg,
      onError: Colors.white,
    ),
  );

  final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: AppColors.textPrimary,
    displayColor: AppColors.textPrimary,
  );

  return base.copyWith(
    textTheme: textTheme,
    primaryTextTheme: textTheme,
    iconTheme: const IconThemeData(color: AppColors.textSecondary, size: 18),
    dividerTheme: const DividerThemeData(color: AppColors.border, space: 1, thickness: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      border: OutlineInputBorder(
        borderRadius: AppDecorations.controlRadius,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppDecorations.controlRadius,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppDecorations.controlRadius,
        borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
      ),
      hintStyle: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
      labelStyle: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.surface,
      surfaceTintColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppDecorations.cardRadius),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: const RoundedRectangleBorder(borderRadius: AppDecorations.controlRadius),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: const RoundedRectangleBorder(borderRadius: AppDecorations.controlRadius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.border),
        textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: const RoundedRectangleBorder(borderRadius: AppDecorations.controlRadius),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        shape: const RoundedRectangleBorder(borderRadius: AppDecorations.controlRadius),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.textPrimary,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.background,
      side: const BorderSide(color: AppColors.border),
      labelStyle: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      shape: const RoundedRectangleBorder(borderRadius: AppDecorations.controlRadius),
      selectedColor: AppColors.primarySoft,
      checkmarkColor: AppColors.primary,
    ),
  );
}

abstract final class AppTextStyles {
  static TextStyle pageTitle(BuildContext c) => Theme.of(c).textTheme.titleMedium!.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      );

  static TextStyle sectionTitle(BuildContext c) => Theme.of(c).textTheme.titleSmall!.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      );

  static TextStyle hero(BuildContext c) => Theme.of(c).textTheme.headlineSmall!.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      );

  static TextStyle stat(BuildContext c) => Theme.of(c).textTheme.headlineMedium!.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  static TextStyle body(BuildContext c) => Theme.of(c).textTheme.bodyMedium!.copyWith(
        fontSize: 13,
        color: AppColors.textPrimary,
      );

  static TextStyle small(BuildContext c) => Theme.of(c).textTheme.bodySmall!.copyWith(
        fontSize: 12,
        color: AppColors.textSecondary,
      );

  static TextStyle muted(BuildContext c) => Theme.of(c).textTheme.bodySmall!.copyWith(
        fontSize: 12,
        color: AppColors.textMuted,
      );

  static TextStyle navLabel(BuildContext c) => Theme.of(c).textTheme.bodyMedium!.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w500,
      );
}
