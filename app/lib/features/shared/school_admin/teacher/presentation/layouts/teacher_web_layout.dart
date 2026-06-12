import 'package:flutter/material.dart';

/// **Web-first** chrome for teacher flows: persistent left rail + main content.
///
/// Does not replace [ProfTeacherShellScreen] in the router by itself — use as a
/// building block inside [ResponsiveBuilder] or when composing experimental shells.
/// Navigation destinations should be wired to [GoRouter] by the caller (shell).
class TeacherWebLayout extends StatelessWidget {
  const TeacherWebLayout({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.actions = const [],
    this.navigationRail,
  });

  /// Routed page body (dashboard, lists, forms).
  final Widget child;

  /// Optional top strip title when no custom [leading] app bar is used.
  final String? title;

  final Widget? leading;
  final List<Widget> actions;

  /// Optional custom rail; when null, a minimal placeholder rail is shown so the
  /// layout reads clearly as “desktop product UI”.
  final NavigationRail? navigationRail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rail = navigationRail ??
        NavigationRail(
          selectedIndex: 0,
          onDestinationSelected: (_) {},
          labelType: NavigationRailLabelType.all,
          destinations: const [
            NavigationRailDestination(
              icon: Icon(Icons.dashboard_outlined),
              label: Text('Accueil'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.calendar_month_outlined),
              label: Text('Séances'),
            ),
            NavigationRailDestination(
              icon: Icon(Icons.people_outline),
              label: Text('Élèves'),
            ),
          ],
        );

    return Material(
      color: theme.colorScheme.surface,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            child: rail,
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (title != null || leading != null || actions.isNotEmpty)
                  Material(
                    elevation: 0,
                    color: theme.colorScheme.surface,
                    child: SizedBox(
                      height: kToolbarHeight,
                      child: NavigationToolbar(
                        leading: leading,
                        middle: title != null
                            ? Text(
                                title!,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: actions,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: child,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
