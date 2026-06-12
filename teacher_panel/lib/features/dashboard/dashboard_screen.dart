import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../config/di.dart';
import '../../core/keys.dart';
import '../../core/services/storage_service.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/subject_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_shell.dart';
import '../../core/widgets/avatar_initials.dart';
import '../../core/widgets/group_icon.dart';
import '../../core/widgets/stat_card.dart';
import '../../core/widgets/status_badge.dart';
import '../auth/auth_controller.dart';
import 'dashboard_controller.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String? _registrationWelcome;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _showRegistrationWelcomeIfNeeded();
      if (!mounted) return;
      sl<DashboardController>().loadData();
    });
  }

  Future<void> _showRegistrationWelcomeIfNeeded() async {
    final pending = await StorageService.consumeFirstLoginWelcome();
    if (!pending.pending || !mounted) return;

    final message = StorageService.buildWelcomeMessage(
      civilite: pending.civilite,
      prenom: pending.prenom ?? '',
      nom: pending.nom ?? '',
    );
    _registrationWelcome = message;
    rootScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 6),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = sl<DashboardController>();
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        return AppShellPage(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _WelcomeRow(summary: ctrl.data, registrationWelcome: _registrationWelcome),
              const SizedBox(height: 20),
              if (ctrl.error != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    ctrl.error!,
                    style: AppTextStyles.small(context).copyWith(color: AppColors.dangerFg),
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: ctrl.isLoading ? null : () => ctrl.loadData(),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (ctrl.isLoading)
                const Expanded(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                )
              else ...[
                _StatsRow(data: ctrl.data),
                const SizedBox(height: 20),
                _GroupsAndLiveRow(data: ctrl.data),
                const SizedBox(height: 20),
                _AttendanceAndActionsRow(data: ctrl.data),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _WelcomeRow extends StatelessWidget {
  const _WelcomeRow({required this.summary, this.registrationWelcome});

  final DashboardSummary summary;
  final String? registrationWelcome;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final name = auth.displayName?.trim();
    final first = (name != null && name.isNotEmpty) ? name.split(' ').first : 'Teacher';
    final liveToday = summary.upcomingSessions.where((s) {
      final st = (s['status'] as String?)?.toLowerCase() ?? '';
      return st == 'live';
    }).length;
    final headline = registrationWelcome?.trim().isNotEmpty == true
        ? registrationWelcome!.trim()
        : 'Good morning, $first 👋';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(headline, style: AppTextStyles.hero(context)),
        const SizedBox(height: 4),
        Text(
          summary.totalGroups == 0 && summary.totalStudents == 0
              ? 'Welcome — create groups and add students to see activity here.'
              : 'You have $liveToday live class(es) today · ${summary.totalStudents} students across ${summary.totalGroups} groups.',
          style: AppTextStyles.small(context),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.data});

  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final isWide = c.maxWidth >= 1100;
        final cards = [
          StatCard(
            label: 'Total groups',
            value: '${data.totalGroups}',
            subtitle: data.totalStudents > 0 ? '${data.totalStudents} students total' : 'No students yet',
            trailing: data.totalGroups > 0
                ? const StatPill(label: 'Active', tone: BadgeTone.success)
                : null,
          ),
          StatCard(
            label: 'Lessons published',
            value: '${data.lessonsPublished}',
            subtitle: 'All time',
          ),
          StatCard(
            label: 'Live classes',
            value: '${data.liveClassesThisMonth}',
            subtitle: 'this month',
          ),
          StatCard(
            label: 'Avg. grade',
            value: data.avgGrade.toStringAsFixed(1),
            unit: '/20',
            subtitle: 'Across your groups',
          ),
        ];
        if (isWide) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        return GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 16,
          mainAxisSpacing: 16,
          childAspectRatio: 2.6,
          children: cards,
        );
      },
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.title,
    this.action,
    required this.child,
  });

  final String title;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppDecorations.card(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: AppTextStyles.sectionTitle(context))),
              if (action != null) action!,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _GroupsAndLiveRow extends StatelessWidget {
  const _GroupsAndLiveRow({required this.data});

  final DashboardSummary data;

  @override
  Widget build(BuildContext context) {
    final groups = data.recentGroups;
    final live = data.upcomingSessions;

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1000;
        final groupsCard = _DashboardCard(
          title: 'My groups',
          action: TextButton(onPressed: () => context.go('/groups'), child: const Text('View all')),
          child: groups.isEmpty
              ? Text('No groups yet.', style: AppTextStyles.muted(context))
              : Column(
                  children: [
                    for (int i = 0; i < groups.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            GroupIcon(
                              label: '${groups[i]['name']}',
                              glyph: SubjectIcons.glyphFor('${groups[i]['niveau_nom'] ?? groups[i]['name']}'),
                              tintKey: '${groups[i]['name']}',
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${groups[i]['name']}',
                                    style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    (groups[i]['niveau_nom'] as String?)?.isNotEmpty == true
                                        ? '${groups[i]['niveau_nom']}'
                                        : '—',
                                    style: AppTextStyles.muted(context),
                                  ),
                                ],
                              ),
                            ),
                            Text('${groups[i]['student_count'] ?? 0} students', style: AppTextStyles.small(context)),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        );

        final liveCard = _DashboardCard(
          title: 'Upcoming & live',
          action: TextButton(onPressed: () => context.go('/live'), child: const Text('Schedule')),
          child: live.isEmpty
              ? Text('No upcoming sessions.', style: AppTextStyles.muted(context))
              : Column(
                  children: [
                    for (int i = 0; i < live.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            GroupDot(tintKey: '${live[i]['group_name'] ?? live[i]['title']}'),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${live[i]['title'] ?? ''}',
                                    style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${live[i]['group_name'] ?? ''} · ${live[i]['starts_at'] ?? ''}',
                                    style: AppTextStyles.muted(context),
                                  ),
                                ],
                              ),
                            ),
                            if ((live[i]['status'] as String?)?.toLowerCase() == 'live')
                              const StatusBadge(label: 'Live', tone: BadgeTone.danger, dot: true)
                            else
                              const StatusBadge(label: 'Upcoming', tone: BadgeTone.primary),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        );

        if (!wide) {
          return Column(children: [groupsCard, const SizedBox(height: 16), liveCard]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 3, child: groupsCard),
            const SizedBox(width: 16),
            Expanded(flex: 2, child: liveCard),
          ],
        );
      },
    );
  }
}

class _AttendanceAndActionsRow extends StatelessWidget {
  const _AttendanceAndActionsRow({required this.data});

  final DashboardSummary data;

  static _AttStatus _mapStatus(String? s) {
    switch ((s ?? '').toLowerCase()) {
      case 'late':
        return _AttStatus.late;
      case 'absent':
        return _AttStatus.absent;
      default:
        return _AttStatus.present;
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = data.recentAttendance;

    return LayoutBuilder(
      builder: (context, c) {
        final wide = c.maxWidth >= 1000;

        final attendance = _DashboardCard(
          title: 'Recent attendance',
          action: TextButton(onPressed: () => context.go('/attendance'), child: const Text('Open')),
          child: rows.isEmpty
              ? Text('No attendance marks yet.', style: AppTextStyles.muted(context))
              : Column(
                  children: [
                    for (int i = 0; i < rows.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            AvatarInitials(
                              name: '${rows[i]['student_name']}',
                              tintKey: '${rows[i]['group_name']}',
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${rows[i]['student_name']}',
                                    style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${rows[i]['group_name']} · ${rows[i]['date']}',
                                    style: AppTextStyles.muted(context),
                                  ),
                                ],
                              ),
                            ),
                            switch (_mapStatus(rows[i]['status'] as String?)) {
                              _AttStatus.present =>
                                const StatusBadge(label: 'Present', tone: BadgeTone.success, dot: true),
                              _AttStatus.late =>
                                const StatusBadge(label: 'Late', tone: BadgeTone.warning, dot: true),
                              _AttStatus.absent =>
                                const StatusBadge(label: 'Absent', tone: BadgeTone.danger, dot: true),
                            },
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
        );

        final actions = _DashboardCard(
          title: 'Quick actions',
          child: Column(
            children: [
              _QuickAction(icon: Icons.menu_book_outlined, label: 'Add lesson', onTap: () => context.go('/lessons')),
              _QuickAction(icon: Icons.event_available_outlined, label: 'Mark attendance', onTap: () => context.go('/attendance')),
              _QuickAction(icon: Icons.person_add_alt_outlined, label: 'Add student', onTap: () => context.go('/groups')),
              _QuickAction(icon: Icons.assignment_outlined, label: 'Assign homework', onTap: () => context.go('/homework')),
              _QuickAction(icon: Icons.chat_outlined, label: 'Message a parent', onTap: () => context.go('/messages')),
            ],
          ),
        );

        if (!wide) {
          return Column(children: [attendance, const SizedBox(height: 16), actions]);
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: attendance),
            const SizedBox(width: 16),
            Expanded(flex: 1, child: actions),
          ],
        );
      },
    );
  }
}

enum _AttStatus { present, late, absent }

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppDecorations.controlRadius,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: AppTextStyles.body(context).copyWith(fontWeight: FontWeight.w500)),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}
