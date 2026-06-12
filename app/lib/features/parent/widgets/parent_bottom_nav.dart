import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/parent/controllers/parent_messages_controller.dart';
import 'package:profexcellent/locator.dart';

const Color _kActive = Color(0xFF534AB7);
const Color _kInactive = Color(0xFFA0A0B0);
const Color _kBorder = Color(0xFFEBEBEB);

/// Bottom navigation for centre parent workspace (`/parent/home` … `/parent/profile`).
class ParentBottomNav extends StatelessWidget {
  const ParentBottomNav({super.key});

  static const _tabs = <_TabSpec>[
    _TabSpec('/parent/home', Icons.home_outlined, 'Home'),
    _TabSpec('/parent/progress', Icons.bar_chart_outlined, 'Progress'),
    _TabSpec('/parent/messages', Icons.message_outlined, 'Messages'),
    _TabSpec('/parent/profile', Icons.person_outlined, 'Profile'),
  ];

  int _indexForLocation(String loc) {
    for (var i = 0; i < _tabs.length; i++) {
      final p = _tabs[i].path;
      if (loc == p || loc.startsWith('$p/')) return i;
    }
    if (loc.startsWith('/parent/messages')) return 2;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    final idx = _indexForLocation(loc);
    final msg = locator<ParentMessagesController>();
    final unread = msg.totalUnread;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _kBorder, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: List.generate(_tabs.length, (i) {
              final t = _tabs[i];
              final sel = i == idx;
              final color = sel ? _kActive : _kInactive;
              Widget icon = Icon(t.icon, color: color, size: 24);
              if (i == 2 && unread > 0) {
                icon = Badge(
                  label: Text('$unread'),
                  child: Icon(t.icon, color: color, size: 24),
                );
              }
              return Expanded(
                child: InkWell(
                  onTap: () => context.go(t.path),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      icon,
                      const SizedBox(height: 2),
                      Text(
                        t.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: sel ? FontWeight.w600 : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _TabSpec {
  const _TabSpec(this.path, this.icon, this.label);

  final String path;
  final IconData icon;
  final String label;
}
