/// Breakpoints for hybrid school_admin layouts (aligned with common Flutter / web practice
/// and the existing teacher shell desktop threshold ~1024).
library school_admin_breakpoints;

/// Canonical width thresholds used by [ResponsiveBuilder].
abstract final class SchoolAdminBreakpoints {
  /// Layouts below this width use [ResponsiveSlot.mobile].
  static const double mobileMax = 599;

  /// Tablet range: [tabletMin]–[tabletMax].
  static const double tabletMin = 600;
  static const double tabletMax = 1023;

  /// Web-first teacher / wide dashboards from this width upward.
  static const double desktopMin = 1024;
}

/// Resolved layout bucket for the current viewport width.
enum ResponsiveLayoutSize {
  mobile,
  tablet,
  desktop,
}

/// Maps a width in logical pixels to a [ResponsiveLayoutSize].
ResponsiveLayoutSize responsiveLayoutSizeOf(double width) {
  if (width >= SchoolAdminBreakpoints.desktopMin) {
    return ResponsiveLayoutSize.desktop;
  }
  if (width >= SchoolAdminBreakpoints.tabletMin) {
    return ResponsiveLayoutSize.tablet;
  }
  return ResponsiveLayoutSize.mobile;
}
