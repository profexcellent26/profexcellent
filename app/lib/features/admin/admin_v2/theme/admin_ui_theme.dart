import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// ProfExcellent centre admin — Ready LMS–aligned design tokens (Material 3).
abstract final class AdminUiColors {
  // Legacy static tokens used outside the shell (kept for compatibility).
  static const Color primary = Color(0xFF4F46E5);
  static const Color primaryLight = Color(0xFFEEF2FF);
  static const Color secondary = Color(0xFF7C3AED);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color border = Color(0xFFE5E7EB);
  static const Color bgPage = Color(0xFFF9FAFB);
  static const Color bgCard = Color(0xFFFFFFFF);

  /// Competitor-style navy rail + cyan active pill (works with LTR layout).
  static const Color sidebarNavy = Color(0xFF1E3A8A);
  static const Color sidebarCyan = Color(0xFF06B6D4);
  static const Color sidebarBg = sidebarNavy;
  static const Color topBarBg = Color(0xFFFFFFFF);

  static const Color sidebarBorder = Color(0x33FFFFFF);
  static const double sidebarWidth = 260;
  static const double sidebarWidthCollapsed = 72;
  static const double sidebarItemHeight = 44;
  static const Color sidebarActiveColor = Color(0xFFFFFFFF);
  static const Color sidebarActiveBg = sidebarCyan;
  static const Color sidebarTextColor = Color(0xE6FFFFFF);
  static const Color sidebarIconColor = Color(0xB3FFFFFF);
  static const Color sidebarSectionColor = Color(0x80FFFFFF);
  static const Color sidebarHoverBg = Color(0x1AFFFFFF);

  static const Color topBarBorder = Color(0xFFE5E7EB);
  static const double topBarHeight = 64;

  static const Color contentBg = bgPage;
  static const double contentPadding = 24;

  /// Muted panels, icon wells, subtle fills.
  static const Color surfaceMuted = Color(0xFFF3F4F6);
  static const Color borderStrong = Color(0xFFD1D5DB);
  static const Color errorMuted = Color(0xFFFEF2F2);

  static const Color tableHeader = primary;
  static const Color tableHeaderText = Color(0xFFFFFFFF);
  static const Color rowHover = Color(0xFFFAFAFA);
  static const Color rowStripeOdd = Color(0xFFFAFAFE);
  static const Color sectionLabel = textSecondary;

  /// EduSchoolConnect-style accents (chips, export dialog).
  static const Color escTeal = Color(0xFF0D9488);
  static const Color escTealMuted = Color(0xFFCCFBF1);
  static const Color escAmber = Color(0xFFF59E0B);
  static const Color escTableHeaderBg = Color(0xFFF3F4F6);

  static const AdminUiPalette lightColors = AdminUiPalette(
    sidebarBg: Color(0xFF1E3A8A),
    sidebarBorder: Color(0x33FFFFFF),
    topBarBg: Color(0xFFFFFFFF),
    contentBg: Color(0xFFF9FAFB),
    cardBg: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF111827),
    textSecondary: Color(0xFF6B7280),
    borderColor: Color(0xFFE5E7EB),
    tableHeader: Color(0xFF4F46E5),
    tableRowHover: Color(0xFFF9FAFB),
    inputBg: Color(0xFFFFFFFF),
    inputBorder: Color(0xFFE5E7EB),
    sidebarActive: Color(0xFFFFFFFF),
    sidebarActiveBg: Color(0xFF06B6D4),
    sidebarItemText: Color(0xE6FFFFFF),
    sidebarItemIcon: Color(0xB3FFFFFF),
    sidebarSectionLabel: Color(0x99FFFFFF),
    userCardBg: Color(0x14FFFFFF),
    userCardBorder: Color(0x33FFFFFF),
  );

  static const AdminUiPalette darkColors = AdminUiPalette(
    sidebarBg: Color(0xFF0F172A),
    sidebarBorder: Color(0xFF1E293B),
    topBarBg: Color(0xFF0F172A),
    contentBg: Color(0xFF0D1117),
    cardBg: Color(0xFF1E293B),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    borderColor: Color(0xFF334155),
    tableHeader: Color(0xFF4F46E5),
    tableRowHover: Color(0xFF243044),
    inputBg: Color(0xFF1E293B),
    inputBorder: Color(0xFF334155),
    sidebarActive: Color(0xFFA5B4FC),
    sidebarActiveBg: Color(0xFF312E81),
    sidebarItemText: Color(0xFFCBD5E1),
    sidebarItemIcon: Color(0xFF64748B),
    sidebarSectionLabel: Color(0xFF64748B),
    userCardBg: Color(0xFF1E293B),
    userCardBorder: Color(0xFF334155),
  );

  static AdminUiPalette of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? darkColors : lightColors;
  }
}

class AdminUiPalette {
  const AdminUiPalette({
    required this.sidebarBg,
    required this.sidebarBorder,
    required this.topBarBg,
    required this.contentBg,
    required this.cardBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.borderColor,
    required this.tableHeader,
    required this.tableRowHover,
    required this.inputBg,
    required this.inputBorder,
    required this.sidebarActive,
    required this.sidebarActiveBg,
    required this.sidebarItemText,
    required this.sidebarItemIcon,
    required this.sidebarSectionLabel,
    required this.userCardBg,
    required this.userCardBorder,
  });

  final Color sidebarBg;
  final Color sidebarBorder;
  final Color topBarBg;
  final Color contentBg;
  final Color cardBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color borderColor;
  final Color tableHeader;
  final Color tableRowHover;
  final Color inputBg;
  final Color inputBorder;
  final Color sidebarActive;
  final Color sidebarActiveBg;
  final Color sidebarItemText;
  final Color sidebarItemIcon;
  final Color sidebarSectionLabel;
  final Color userCardBg;
  final Color userCardBorder;

  // Standardized semantic aliases for dark-mode refactor.
  Color get background => contentBg;
  Color get surface => cardBg;
  Color get surfaceSecondary => inputBg;
  Color get border => borderColor;
  Color get primary => AdminUiColors.primary;
  Color get hover => tableRowHover;
  Color get onPrimary => const Color(0xFFFFFFFF);
  Color get transparent => const Color(0x00000000);
}

abstract final class AdminUiSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

abstract final class AdminUiRadius {
  static const double sm = 6;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
}

/// Durations and curves for admin micro-interactions (Stripe / Linear–style).
abstract final class AdminUiMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration medium = Duration(milliseconds: 220);
  static const Curve emphasizedDecelerate = Curves.easeOutCubic;
  static const Curve standard = Curves.easeOut;
}

abstract final class AdminUiShadows {
  static List<BoxShadow> get card => [
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.08),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];

  /// Primary data surfaces: soft depth without heavy elevation.
  static List<BoxShadow> get cardElevated => [
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.06),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.04),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];
  static List<BoxShadow> get topBar => [
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.05),
          blurRadius: 3,
          offset: const Offset(0, 1),
        ),
      ];
  static List<BoxShadow> get dropdown => [
        BoxShadow(
          color: const Color(0xFF000000).withValues(alpha: 0.15),
          blurRadius: 25,
          offset: const Offset(0, 10),
        ),
      ];
  static List<BoxShadow> get emptyStateIcon => [
        BoxShadow(
          color: AdminUiColors.primary.withValues(alpha: 0.14),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ];
}

/// Horizontal inset for page content inside the shell (aligns with chrome).
abstract final class AdminUiLayout {
  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(24, 20, 24, 24);
  static const double pageGutter = 24;
}

ThemeData adminUiThemeOverlay(BuildContext context) {
  final base = Theme.of(context);
  final c = AdminUiColors.of(context);
  // Centre admin UI stays visually consistent (Inter) regardless of app locale / RTL.
  final textTheme = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: c.textPrimary,
    displayColor: c.textPrimary,
  );

  final cs = ColorScheme.fromSeed(
    seedColor: AdminUiColors.sidebarNavy,
    primary: AdminUiColors.sidebarNavy,
    secondary: AdminUiColors.secondary,
    surface: c.cardBg,
    error: AdminUiColors.error,
    brightness: Theme.of(context).brightness,
  );

  return base.copyWith(
    colorScheme: cs,
    textTheme: textTheme,
    scaffoldBackgroundColor: c.contentBg,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AdminUiColors.sidebarNavy,
        foregroundColor: c.onPrimary,
        minimumSize: const Size(88, 44),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
        ),
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AdminUiColors.textSecondary,
        side: BorderSide(color: c.borderColor),
        minimumSize: const Size(88, 44),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AdminUiRadius.md),
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.inputBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: c.textSecondary,
        fontFamily: GoogleFonts.inter().fontFamily,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminUiRadius.md),
        borderSide: BorderSide(color: c.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminUiRadius.md),
        borderSide: BorderSide(color: c.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminUiRadius.md),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AdminUiRadius.md),
        borderSide: const BorderSide(color: AdminUiColors.error),
      ),
    ),
  );
}

Widget adminUiContentBackground({required Widget child}) {
  return Builder(
    builder: (context) {
      final c = AdminUiColors.of(context);
      final isDark = Theme.of(context).brightness == Brightness.dark;
      return DecoratedBox(
        decoration: BoxDecoration(
          color: c.contentBg,
          gradient: isDark
              ? null
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFFAFBFC),
                    Color(0xFFF9FAFB),
                    Color(0xFFF3F4F6),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
        ),
        child: child,
      );
    },
  );
}
