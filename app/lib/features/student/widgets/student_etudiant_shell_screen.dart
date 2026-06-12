import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class EtudiantV2ShellScreen extends StatelessWidget {
  const EtudiantV2ShellScreen({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final items = const [
      ('/student/home', Icons.home_outlined, 'etudiant_v2.nav.dashboard'),
      ('/etudiant/seances', Icons.calendar_month_outlined, 'etudiant_v2.nav.seances'),
      ('/etudiant/formations', Icons.menu_book_outlined, 'etudiant_v2.nav.formations'),
      ('/etudiant/live', Icons.podcasts_outlined, 'etudiant_v2.nav.live'),
      ('/etudiant/paiements', Icons.payments_outlined, 'etudiant_v2.nav.paiements'),
      ('/etudiant/rapports', Icons.bar_chart_outlined, 'etudiant_v2.nav.rapports'),
    ];
    final index = items.indexWhere((e) => path.startsWith(e.$1)).clamp(0, items.length - 1);
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => context.go(items[i].$1),
        destinations: [
          for (final it in items) NavigationDestination(icon: Icon(it.$2), label: it.$3.tr()),
        ],
      ),
    );
  }
}
