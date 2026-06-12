import 'package:flutter/material.dart';
import 'package:profexcellent/features/shared/school_admin/shared/responsive/breakpoints.dart';

/// Picks **mobile**, **tablet**, or **desktop** child based on the parent max width.
///
/// Typical teacher hybrid usage:
/// ```dart
/// ResponsiveBuilder(
///   mobile: TeacherMobileLayout(child: page),
///   tablet: TeacherMobileLayout(child: page),
///   desktop: TeacherWebLayout(child: page),
/// )
/// ```
class ResponsiveBuilder extends StatelessWidget {
  const ResponsiveBuilder({
    super.key,
    required this.mobile,
    this.tablet,
    required this.desktop,
  });

  /// Narrow screens (&lt; [SchoolAdminBreakpoints.tabletMin]).
  final Widget mobile;

  /// Medium screens. Defaults to [mobile] when omitted.
  final Widget? tablet;

  /// Wide screens (&gt;= [SchoolAdminBreakpoints.desktopMin]) — web-first teacher, etc.
  final Widget desktop;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final size = responsiveLayoutSizeOf(width);
        switch (size) {
          case ResponsiveLayoutSize.desktop:
            return desktop;
          case ResponsiveLayoutSize.tablet:
            return tablet ?? mobile;
          case ResponsiveLayoutSize.mobile:
            return mobile;
        }
      },
    );
  }
}
