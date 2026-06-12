import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/student/controllers/student_homework_controller.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/features/student/controllers/student_messages_controller.dart';
import 'package:provider/provider.dart';

const Color _kActive = Color(0xFF534AB7);
const Color _kInactive = Color(0xFFA0A0B0);
const Color _kBorder = Color(0xFFEBEBEB);

/// Five-tab navigation for centre élève (`StudentShell`).
class StudentBottomNav extends StatelessWidget {
  const StudentBottomNav({super.key});

  static int indexForPath(String path) {
    if (path.startsWith('/student/home')) return 0;
    if (path.startsWith('/student/lessons')) return 1;
    if (path == '/student/live') return 2;
    if (path.startsWith('/student/homework')) return 3;
    if (path.startsWith('/student/profile') ||
        path.startsWith('/student/messages') ||
        path.startsWith('/student/grades') ||
        path.startsWith('/student/attendance')) {
      return 4;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final path = GoRouterState.of(context).uri.path;
    final selected = indexForPath(path);
    final liveCtrl = context.watch<StudentLiveController>();
    final hwCtrl = context.watch<StudentHomeworkController>();
    final msgCtrl = context.watch<StudentMessagesController>();

    final pendingHw = hwCtrl.homework
        .where((h) => h.status == 'pending')
        .length;
    final unread = msgCtrl.totalUnread;
    final liveDot = liveCtrl.liveNow.isNotEmpty;

    return Material(
      color: Colors.white,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: _kBorder, width: 0.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  label: 'Home',
                  icon: Icons.home_outlined,
                  selected: selected == 0,
                  onTap: () => context.go('/student/home'),
                ),
                _NavItem(
                  label: 'Lessons',
                  icon: Icons.book_outlined,
                  selected: selected == 1,
                  onTap: () => context.go('/student/lessons'),
                ),
                _LiveNavItem(
                  selected: selected == 2,
                  showPulse: liveDot,
                  onTap: () => context.go('/student/live'),
                ),
                _NavItem(
                  label: 'Homework',
                  icon: Icons.assignment_outlined,
                  selected: selected == 3,
                  badgeCount: pendingHw > 0 ? pendingHw : null,
                  badgeColor: Colors.amber.shade700,
                  onTap: () => context.go('/student/homework'),
                ),
                _NavItem(
                  label: 'Profile',
                  icon: Icons.person_outlined,
                  selected: selected == 4,
                  badgeCount: unread > 0 ? unread : null,
                  badgeColor: _kActive,
                  onTap: () => context.go('/student/profile'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.badgeCount,
    this.badgeColor,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final int? badgeCount;
  final Color? badgeColor;

  @override
  Widget build(BuildContext context) {
    final c = selected ? _kActive : _kInactive;
    Widget iconW = Icon(icon, color: c, size: 26);
    if (badgeCount != null && badgeColor != null) {
      iconW = Badge(
        label: Text(
          badgeCount! > 99 ? '99+' : '$badgeCount',
          style: const TextStyle(fontSize: 10, color: Colors.white),
        ),
        backgroundColor: badgeColor,
        child: Icon(icon, color: c, size: 26),
      );
    }
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              iconW,
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiveNavItem extends StatefulWidget {
  const _LiveNavItem({
    required this.selected,
    required this.showPulse,
    required this.onTap,
  });

  final bool selected;
  final bool showPulse;
  final VoidCallback onTap;

  @override
  State<_LiveNavItem> createState() => _LiveNavItemState();
}

class _LiveNavItemState extends State<_LiveNavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.showPulse) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant _LiveNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.showPulse && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
    if (!widget.showPulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.reset();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.selected ? _kActive : _kInactive;
    return Expanded(
      child: InkWell(
        onTap: widget.onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(Icons.videocam_outlined, color: c, size: 26),
                  if (widget.showPulse)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: FadeTransition(
                        opacity: _pulse.drive(Tween(begin: 0.35, end: 1)),
                        child: Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Live',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight:
                      widget.selected ? FontWeight.w600 : FontWeight.w400,
                  color: c,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
