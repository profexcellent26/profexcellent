import 'package:flutter/material.dart';

/// **Mobile-first** shell for student flows: primary content + optional bottom navigation.
///
/// Matches the mental model of [EtudiantV2ShellScreen] (bottom bar) while staying a
/// reusable layout primitive you can wrap around routed children.
class StudentMobileLayout extends StatelessWidget {
  const StudentMobileLayout({
    super.key,
    required this.child,
    this.appBar,
    this.bottomNavigationBar,
    this.fab,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget child;
  final PreferredSizeWidget? appBar;
  final Widget? bottomNavigationBar;
  final Widget? fab;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: appBar,
      body: child,
      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: fab,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
  }
}
