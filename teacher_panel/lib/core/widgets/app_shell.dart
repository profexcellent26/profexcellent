import 'package:flutter/material.dart';
import 'package:profexcellent_teacher/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../constants/app_colors.dart';
import '../state/app_shell_controller.dart';
import '../state/teacher_profile_controller.dart';
import 'sidebar.dart';
import 'topbar.dart';

/// Common shell wrapping every authenticated screen with the sidebar + top bar.
class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.child});

  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TeacherProfileController>().loadIfNeeded();
    });
  }

  String _titleFor(BuildContext context, String location) {
    final l = AppLocalizations.of(context)!;
    for (final s in teacherNavLayout) {
      for (final item in s.items) {
        if (location.startsWith(item.path)) {
          return sidebarItemLabel(l, item.path);
        }
      }
    }
    if (location.startsWith('/profile')) {
      return l.profile;
    }
    if (location.startsWith('/salaries')) {
      return l.salaries;
    }
    return l.app_brand;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final title = _titleFor(context, location);
    final shell = context.watch<AppShellController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            width: shell.sidebarWidth,
            child: ClipRect(
              child: Sidebar(collapsed: shell.sidebarCollapsed),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                TopBar(
                  title: title,
                  onMenuPressed: () => context.read<AppShellController>().toggleSidebar(),
                ),
                Expanded(child: widget.child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Standard padded scrollable content area used inside [AppShell].
class AppShellPage extends StatelessWidget {
  const AppShellPage({super.key, required this.child, this.padding = const EdgeInsets.all(24)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: padding,
      child: child,
    );
  }
}
