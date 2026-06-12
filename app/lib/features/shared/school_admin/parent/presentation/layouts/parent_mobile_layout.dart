import 'package:flutter/material.dart';

/// **Mobile-first** shell for parent / guardian flows.
///
/// Same structure as [StudentMobileLayout] — bottom navigation is optional and should
/// be driven by [GoRouter] or your tab state when mirroring `/parent/*` routes.
class ParentMobileLayout extends StatelessWidget {
  const ParentMobileLayout({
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
