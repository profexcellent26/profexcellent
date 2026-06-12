import 'package:flutter/material.dart';

/// **Mobile-first** chrome for teacher flows: full-width content under a compact app bar.
///
/// Pair with [ResponsiveBuilder] for tablet width as well when you want the same
/// mobile pattern on iPad-sized devices.
class TeacherMobileLayout extends StatelessWidget {
  const TeacherMobileLayout({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.fab,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final List<Widget> actions;
  final Widget? fab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: (title != null || leading != null || actions.isNotEmpty)
          ? AppBar(
              title: title != null ? Text(title!) : null,
              leading: leading,
              actions: actions,
            )
          : null,
      body: child,
      floatingActionButton: fab,
    );
  }
}
