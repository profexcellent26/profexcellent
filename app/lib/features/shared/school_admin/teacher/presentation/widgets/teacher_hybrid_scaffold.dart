import 'package:flutter/material.dart';
import 'package:profexcellent/features/shared/school_admin/shared/responsive/responsive_builder.dart';
import 'package:profexcellent/features/shared/school_admin/teacher/presentation/layouts/teacher_mobile_layout.dart';
import 'package:profexcellent/features/shared/school_admin/teacher/presentation/layouts/teacher_web_layout.dart';

/// Applies the **teacher hybrid strategy**: web dashboard on desktop, mobile scaffold
/// on phone / tablet (tablet uses [TeacherMobileLayout] by default — override via
/// [ResponsiveBuilder] if you ship a dedicated tablet layout).
class TeacherHybridScaffold extends StatelessWidget {
  const TeacherHybridScaffold({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.fab,
    this.navigationRail,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? fab;
  final NavigationRail? navigationRail;

  @override
  Widget build(BuildContext context) {
    return ResponsiveBuilder(
      mobile: TeacherMobileLayout(
        title: title,
        leading: leading,
        actions: actions,
        fab: fab,
        child: child,
      ),
      tablet: TeacherMobileLayout(
        title: title,
        leading: leading,
        actions: actions,
        fab: fab,
        child: child,
      ),
      desktop: TeacherWebLayout(
        title: title,
        leading: leading,
        actions: actions,
        navigationRail: navigationRail,
        child: child,
      ),
    );
  }
}
