import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ProfExcellent design tokens — use these instead of inline colors/sizes.
abstract final class AppColors {
  static const Color primary = Color(0xFF4F46E5);
  static const Color secondary = Color(0xFF06B6D4);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const Color darkBg = Color(0xFF0F172A);
  static const Color lightBg = Color(0xFFF8FAFC);

  static const Color darkSurface = Color(0xFF1E293B);
  static const Color lightSurface = Color(0xFFFFFFFF);

  static const Color darkOnSurface = Color(0xFFF1F5F9);
  static const Color lightOnSurface = Color(0xFF0F172A);

  static const Color outlineLight = Color(0xFFE2E8F0);
  static const Color outlineDark = Color(0xFF334155);
}

abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
  static const double huge = 64;
}

abstract final class AppRadius {
  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double xlarge = 24;
}

abstract final class AppDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 500);
}

/// Typography: Poppins (Latin). Arabic uses Cairo via [AppTextStyles.forLocale].
abstract final class AppTextStyles {
  static const double _lineHeight = 1.35;

  static TextStyle _base(Color color, double size, FontWeight w) {
    return GoogleFonts.poppins(
      color: color,
      fontSize: size,
      fontWeight: w,
      height: _lineHeight,
    );
  }

  static TextStyle forLocale(
    BuildContext context, {
    required Color color,
    required double size,
    required FontWeight weight,
  }) {
    final code = Localizations.localeOf(context).languageCode;
    if (code == 'ar') {
      return GoogleFonts.cairo(
        color: color,
        fontSize: size,
        fontWeight: weight,
        height: _lineHeight,
      );
    }
    return _base(color, size, weight);
  }

  static TextTheme textThemeLight(ColorScheme scheme) {
    final onSurface = scheme.onSurface;
    return TextTheme(
      displayLarge: _base(onSurface, 28, FontWeight.w700),
      displayMedium: _base(onSurface, 22, FontWeight.w600),
      displaySmall: _base(onSurface, 18, FontWeight.w600),
      headlineMedium: _base(onSurface, 22, FontWeight.w600),
      titleLarge: _base(onSurface, 18, FontWeight.w600),
      titleMedium: _base(onSurface, 16, FontWeight.w600),
      bodyLarge: _base(onSurface, 14, FontWeight.w400),
      bodyMedium: _base(onSurface, 14, FontWeight.w400),
      bodySmall: _base(onSurface, 12, FontWeight.w300),
      labelLarge: _base(onSurface, 14, FontWeight.w500),
    );
  }

  static TextTheme textThemeDark(ColorScheme scheme) => textThemeLight(scheme);

  static TextStyle heading1(Color onSurface) => _base(onSurface, 28, FontWeight.w700);
  static TextStyle heading2(Color onSurface) => _base(onSurface, 22, FontWeight.w600);
  static TextStyle heading3(Color onSurface) => _base(onSurface, 18, FontWeight.w600);
  static TextStyle body(Color onSurface) => _base(onSurface, 14, FontWeight.w400);
  static TextStyle caption(Color onSurface) => _base(onSurface, 12, FontWeight.w300);
  static TextStyle label(Color onSurface) => _base(onSurface, 12, FontWeight.w500);
}
