import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:profexcellent/features/parent/controllers/parent_controller.dart';
import 'package:profexcellent/features/parent/models/child_model.dart';
import 'package:profexcellent/features/parent/widgets/child_stat_card.dart';
import 'package:profexcellent/features/parent/widgets/child_switcher.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

class ParentHomeScreen extends StatelessWidget {
  const ParentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = locator<ParentController>();
    return AnimatedBuilder(
      animation: ctrl,
      builder: (context, _) {
        final name = ctrl.dashboard?.parentName ?? '';
        final children = ctrl.dashboard?.children ?? const <ChildSummary>[];
        final active = ctrl.selectedChild;

        return Scaffold(
          backgroundColor: _kBg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            elevation: 0,
            titleSpacing: 16,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello, ${name.isEmpty ? 'Parent' : name} 👋',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ChildSwitcher(
                  children: children,
                  selectedId: ctrl.selectedChildId,
                  onChanged: (id) => ctrl.selectChild(id),
                ),
              ),
            ],
          ),
          body: ctrl.isLoading && children.isEmpty
              ? const Center(child: CircularProgressIndicator(color: _kPurple))
              : RefreshIndicator(
                  color: _kPurple,
                  onRefresh: () => ctrl.loadDashboard(),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      if (active != null) _ActiveChildCard(child: active),
                      const SizedBox(height: 16),
                      _StatsRow(child: active),
                      const SizedBox(height: 20),
                      const Text(
                        'Recent grades',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _RecentGrades(child: active),
                      const SizedBox(height: 20),
                      const Text(
                        'Upcoming classes',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _Upcoming(child: active),
                      const SizedBox(height: 20),
                      const Text(
                        'Homework status',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _HomeworkLine(child: active),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _ActiveChildCard extends StatelessWidget {
  const _ActiveChildCard({required this.child});

  final ChildSummary child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kPurple, Color(0xFF6B5DD3)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            child.name.isEmpty ? 'Your child' : child.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${child.groupName}${child.subject.isNotEmpty ? ' · ${child.subject}' : ''}',
            style: TextStyle(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 12),
          if (child.hasLiveNow)
            Row(
              children: [
                _PulseDot(),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Class in progress',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                  ),
                  onPressed: () => context.go('/parent/progress'),
                  child: const Text('View'),
                ),
              ],
            )
          else if (child.upcomingClasses.isNotEmpty)
            Text(
              'Next: ${child.upcomingClasses.first.subject} · ${child.upcomingClasses.first.time}',
              style: const TextStyle(color: Colors.white70),
            )
          else
            const Text(
              'No upcoming class scheduled',
              style: TextStyle(color: Colors.white70),
            ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween(begin: 0.5, end: 1.0).animate(_c),
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          color: Colors.redAccent,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.child});

  final ChildSummary? child;

  @override
  Widget build(BuildContext context) {
    final att = child?.attendancePct;
    final gr = child?.avgGrade;
    final hw = child?.homeworkCompletionPct;
    return Row(
      children: [
        ChildStatCard(
          label: 'Attendance',
          value: att != null ? '${att.toStringAsFixed(0)}%' : '—',
          icon: Icons.event_available_outlined,
          accentColor: const Color(0xFF2E7D32),
        ),
        const SizedBox(width: 8),
        ChildStatCard(
          label: 'Avg grade',
          value: gr != null ? gr.toStringAsFixed(1) : '—',
          icon: Icons.school_outlined,
          accentColor: _kPurple,
        ),
        const SizedBox(width: 8),
        ChildStatCard(
          label: 'Homework done',
          value: hw != null ? '${hw.toStringAsFixed(0)}%' : '—',
          icon: Icons.assignment_turned_in_outlined,
          accentColor: const Color(0xFFE59800),
        ),
      ],
    );
  }
}

class _RecentGrades extends StatelessWidget {
  const _RecentGrades({required this.child});

  final ChildSummary? child;

  @override
  Widget build(BuildContext context) {
    final rows = child?.recentGrades ?? const [];
    if (rows.isEmpty) {
      return Text(
        'No grades yet',
        style: TextStyle(color: Colors.grey.shade600),
      );
    }
    return Column(
      children: rows
          .map(
            (g) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(g.subject),
                subtitle: Text(g.date),
                trailing: Text(
                  g.grade.toStringAsFixed(1),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kPurple,
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.child});

  final ChildSummary? child;

  @override
  Widget build(BuildContext context) {
    final rows = child?.upcomingClasses ?? const [];
    if (rows.isEmpty) {
      return Text(
        'No upcoming classes',
        style: TextStyle(color: Colors.grey.shade600),
      );
    }
    return Column(
      children: rows
          .map(
            (u) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Text(u.subject),
                subtitle: Text(u.teacherName),
                trailing: Text(
                  u.time,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _HomeworkLine extends StatelessWidget {
  const _HomeworkLine({required this.child});

  final ChildSummary? child;

  @override
  Widget build(BuildContext context) {
    final n = child?.pendingHomeworkCount ?? 0;
    return Text(
      n == 0
          ? 'No pending homework with upcoming due dates.'
          : '$n assignment(s) still due.',
      style: TextStyle(color: Colors.grey.shade700),
    );
  }
}
