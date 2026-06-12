import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';
import 'package:profexcellent/features/notifications/providers/notification_provider.dart';
import 'package:profexcellent/features/student/controllers/student_dashboard_controller.dart';
import 'package:profexcellent/features/student/models/dashboard_summary_model.dart';
import 'package:profexcellent/features/student/models/homework_model.dart';
import 'package:profexcellent/features/student/models/lesson_model.dart';
import 'package:profexcellent/features/student/widgets/homework_card.dart';
import 'package:profexcellent/features/student/widgets/lesson_card.dart';
import 'package:profexcellent/features/student/widgets/student_subject_colors.dart';
import 'package:shimmer/shimmer.dart';

const Color _kBg = Color(0xFFF5F4F8);
const Color _kBrandPurple = Color(0xFF534AB7);

/// Student home dashboard (centre élève / Phase 2).
class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  bool _lastLivePulse = false;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<AuthProvider>().user?.id;
      if (uid != null && uid.isNotEmpty) {
        context.read<NotificationProvider>().refreshUnreadCount(uid);
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _greetingPrefix(DateTime now) {
    final h = now.hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Color _attendanceColor(double? p) {
    if (p == null) return Colors.grey.shade700;
    if (p >= 80) return Colors.green.shade700;
    if (p >= 60) return Colors.amber.shade800;
    return Colors.red.shade700;
  }

  Color _gradeColor(double? v) {
    if (v == null) return Colors.grey.shade700;
    if (v >= 14) return Colors.green.shade700;
    if (v >= 10) return Colors.amber.shade800;
    return Colors.red.shade700;
  }

  Color _homeworkProgressColor(double? p) {
    if (p == null) return Colors.grey.shade700;
    if (p >= 80) return Colors.green.shade700;
    if (p >= 60) return Colors.amber.shade800;
    return Colors.red.shade700;
  }

  String _formatNextSession(BuildContext context, String raw) {
    DateTime? dt;
    try {
      dt = DateFormat('yyyy-MM-dd HH:mm').parse(raw);
    } catch (_) {
      dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    }
    if (dt == null) return raw;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat('EEE d MMM · HH:mm', locale).format(dt.toLocal());
  }

  int _lessonDotIndex(DashboardRecentLesson r, List<DashboardGroupCard> groups) {
    for (var i = 0; i < groups.length; i++) {
      if (groups[i].subject == r.subject) return groups[i].colorIndex;
    }
    return r.subject.hashCode.abs() % 4;
  }

  Widget _sectionHeader(
    BuildContext context, {
    required String title,
    VoidCallback? onViewAll,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          if (onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              child: const Text('View all'),
            ),
        ],
      ),
    );
  }

  Widget _statMini(String label, String value, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skeletonBox(double h, {double? w, double r = 12}) {
    final base = Colors.grey.shade300;
    final hi = Colors.grey.shade100;
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: hi,
      child: Container(
        width: w ?? double.infinity,
        height: h,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(r),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _skeletonBox(22)),
              const SizedBox(width: 12),
              _skeletonBox(40, w: 40, r: 20),
              const SizedBox(width: 8),
              _skeletonBox(40, w: 40, r: 20),
            ],
          ),
          const SizedBox(height: 16),
          _skeletonBox(140, r: 16),
          const SizedBox(height: 16),
          _skeletonBox(110),
          const SizedBox(height: 16),
          _skeletonBox(72),
          _skeletonBox(72),
          _skeletonBox(72),
          const SizedBox(height: 8),
          _skeletonBox(72),
          _skeletonBox(72),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _skeletonBox(88)),
              const SizedBox(width: 8),
              Expanded(child: _skeletonBox(88)),
              const SizedBox(width: 8),
              Expanded(child: _skeletonBox(88)),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<StudentDashboardController>();
    final notifications = context.watch<NotificationProvider>();
    final summary = dash.summary;

    final liveNow =
        summary?.todayClasses.any((c) => c.isLiveNow) ?? false;
    if (liveNow != _lastLivePulse) {
      _lastLivePulse = liveNow;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (liveNow) {
          _pulseCtrl.repeat(reverse: true);
        } else {
          _pulseCtrl.stop();
          _pulseCtrl.reset();
        }
      });
    }

    final displayName = summary?.student.name.trim().isNotEmpty == true
        ? summary!.student.name.trim()
        : (context.watch<AuthProvider>().user?.name ?? '');
    final initials = summary?.student.avatarInitials.isNotEmpty == true
        ? summary!.student.avatarInitials
        : _fallbackInitials(displayName);

    return Scaffold(
      backgroundColor: _kBg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      '${_greetingPrefix(DateTime.now())}, $displayName 👋',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.notifications_none_rounded),
                        color: Colors.grey.shade800,
                        onPressed: () => context.push('/notifications'),
                      ),
                      if (notifications.unreadCount > 0)
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: _kBrandPurple,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  CircleAvatar(
                    backgroundColor: _kBrandPurple,
                    radius: 20,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
          Expanded(
            child: dash.error != null && summary == null && !dash.isLoading
                ? _ErrorBody(onRetry: () => dash.loadSummary())
                : RefreshIndicator(
                    color: _kBrandPurple,
                    onRefresh: () => dash.refresh(),
                    child: dash.isLoading && summary == null
                        ? _buildSkeleton()
                        : _buildScrollBody(context, summary!),
                  ),
          ),
        ],
      ),
    );
  }

  String _fallbackInitials(String name) {
    final p = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (p.isEmpty) return '?';
    if (p.length == 1) {
      return p[0].substring(0, 1).toUpperCase();
    }
    return (p[0].substring(0, 1) + p[1].substring(0, 1)).toUpperCase();
  }

  Widget _buildScrollBody(BuildContext context, DashboardSummaryModel s) {
    final today = s.todayClasses;
    final next = today.isNotEmpty ? today.first : null;
    DashboardTodayClass? live;
    for (final c in today) {
      if (c.isLiveNow) {
        live = c;
        break;
      }
    }

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _todayCard(context, today, next, live),
          _sectionHeader(
            context,
            title: 'My subjects',
          ),
          SizedBox(
            height: 110,
            child: s.groups.isEmpty
                ? Text(
                    'No subjects yet',
                    style: TextStyle(color: Colors.grey.shade600),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: s.groups.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (ctx, i) {
                      final g = s.groups[i];
                      final strip = studentSubjectStripColor(g.colorIndex);
                      return Container(
                        width: 150,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(height: 5, color: strip),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    10, 8, 10, 8),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.subject.isNotEmpty
                                          ? g.subject
                                          : g.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      g.teacherName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      g.nextSession.isEmpty
                                          ? '—'
                                          : _formatNextSession(
                                              context, g.nextSession),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: _kBrandPurple,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          _sectionHeader(
            context,
            title: 'Recent lessons',
            onViewAll: () => context.push('/student/lessons'),
          ),
          if (s.recentLessons.isEmpty)
            Text(
              'No lessons yet',
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...s.recentLessons.map((r) {
              final lm = LessonModel.fromDashboardRecent(
                r,
                colorIndex: _lessonDotIndex(r, s.groups),
              );
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LessonCard(lesson: lm),
              );
            }),
          _sectionHeader(
            context,
            title: 'Homework',
            onViewAll: () => context.push('/student/homework'),
          ),
          if (s.upcomingHomework.isEmpty)
            Text(
              'No homework',
              style: TextStyle(color: Colors.grey.shade600),
            )
          else
            ...s.upcomingHomework.map((h) {
              final hm = HomeworkModel.fromDashboardHomework(h);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HomeworkCard(homework: hm),
              );
            }),
          _sectionHeader(context, title: 'My progress'),
          Row(
            children: [
              _statMini(
                'Attendance',
                s.progress.attendancePct != null
                    ? '${s.progress.attendancePct!.toStringAsFixed(0)}%'
                    : '—',
                _attendanceColor(s.progress.attendancePct),
              ),
              const SizedBox(width: 8),
              _statMini(
                'Avg grade',
                s.progress.avgGrade != null
                    ? '${s.progress.avgGrade!.toStringAsFixed(1)}/20'
                    : '—',
                _gradeColor(s.progress.avgGrade),
              ),
              const SizedBox(width: 8),
              _statMini(
                'Homework',
                s.progress.homeworkCompletionPct != null
                    ? '${s.progress.homeworkCompletionPct!.toStringAsFixed(0)}%'
                    : '—',
                _homeworkProgressColor(s.progress.homeworkCompletionPct),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _todayCard(
    BuildContext context,
    List<DashboardTodayClass> today,
    DashboardTodayClass? next,
    DashboardTodayClass? live,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: _kBrandPurple,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (today.isEmpty)
            const Text(
              'No classes today — enjoy your day! 🎉',
              style: TextStyle(color: Colors.white, fontSize: 15),
            )
          else ...[
            Text(
              'You have ${today.length} classes today',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            if (next != null) ...[
              Text(
                next.subject,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${next.startTime} · ${next.teacherName}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 13,
                ),
              ),
            ],
            if (live != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  AnimatedBuilder(
                    animation: _pulseCtrl,
                    builder: (_, __) {
                      final t = _pulseCtrl.value;
                      final scale = 0.85 + (t * 0.25);
                      return Transform.scale(
                        scale: scale,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.redAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _kBrandPurple,
                        elevation: 2,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () =>
                          context.push('/student/live/${live.id}'),
                      child: const Text(
                        'JOIN NOW',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ] else if (next != null) ...[
              const SizedBox(height: 12),
              Text(
                'Next class at ${next.startTime}',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.92),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.cloud_off_outlined, size: 56, color: Colors.grey.shade500),
            const SizedBox(height: 16),
            Text(
              'Could not load your dashboard',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade800,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: onRetry,
              style: FilledButton.styleFrom(
                backgroundColor: _kBrandPurple,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Backward-compatible name for router / legacy imports.
typedef EtudiantDashboardScreen = StudentHomeScreen;
