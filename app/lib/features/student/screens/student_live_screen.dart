import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:profexcellent/features/student/controllers/student_live_controller.dart';
import 'package:profexcellent/locator.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';

Color subjectDotColor(int index) {
  const colors = [
    Color(0xFF7C3AED),
    Color(0xFF2563EB),
    Color(0xFF059669),
    Color(0xFFEA580C),
  ];
  return colors[index % colors.length];
}

/// Teacher-panel live schedule + join (centre élève / student shell).
class StudentLiveScreen extends StatefulWidget {
  const StudentLiveScreen({super.key});

  @override
  State<StudentLiveScreen> createState() => _StudentLiveScreenState();
}

class _StudentLiveScreenState extends State<StudentLiveScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    final c = locator<StudentLiveController>();
    c.startAutoRefresh();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    locator<StudentLiveController>().stopAutoRefresh();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    await locator<StudentLiveController>().refresh();
  }

  void _openPlayer(int sessionId, {Map<String, String>? meta}) {
    context.push(
      '/student/live/$sessionId',
      extra: meta,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: locator<StudentLiveController>(),
      child: Consumer<StudentLiveController>(
        builder: (context, ctrl, _) {
          return Scaffold(
            appBar: AppBar(title: const Text('Live Classes')),
            body: Column(
              children: [
                if (ctrl.bannerSessionId != null)
                  MaterialBanner(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    backgroundColor: const Color(0xFF4C1D95),
                    leading: const Icon(Icons.live_tv, color: Colors.white),
                    content: Text(
                      ctrl.bannerTitle?.isNotEmpty == true
                          ? 'Live: ${ctrl.bannerTitle}'
                          : 'A class is live now',
                      style: const TextStyle(color: Colors.white),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          final id = ctrl.bannerSessionId;
                          if (id != null) {
                            _openPlayer(id);
                          }
                          ctrl.clearLiveBanner();
                        },
                        child: const Text(
                          'JOIN NOW',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: ctrl.clearLiveBanner,
                      ),
                    ],
                  ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _onRefresh,
                    child: ctrl.isLoading && _allEmpty(ctrl)
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [_ShimmerBlock()],
                          )
                        : FutureBuilder<List<ConnectivityResult>>(
                            future: Connectivity().checkConnectivity(),
                            builder: (context, snap) {
                              final offline = snap.data
                                      ?.contains(ConnectivityResult.none) ==
                                  true;
                              if (offline) {
                                return ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: const [
                                    SizedBox(height: 120),
                                    Icon(Icons.wifi_off),
                                    SizedBox(height: 12),
                                    Center(child: Text('No internet')),
                                  ],
                                );
                              }
                              if (ctrl.error != null && _allEmpty(ctrl)) {
                                return ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    const SizedBox(height: 80),
                                    Icon(Icons.error_outline,
                                        size: 48,
                                        color: Colors.grey.shade600),
                                    const SizedBox(height: 12),
                                    Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text(
                                        ctrl.error!,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                );
                              }
                              if (_allEmpty(ctrl)) {
                                return ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    SizedBox(
                                      height:
                                          MediaQuery.sizeOf(context).height *
                                              0.35,
                                    ),
                                    Icon(Icons.videocam_off_outlined,
                                        size: 56,
                                        color: Colors.grey.shade400),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: Text(
                                        'No classes scheduled',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }

                              return ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                    16, 8, 16, 24),
                                children: [
                                  if (ctrl.liveNow.isNotEmpty) ...[
                                    _liveNowSection(
                                      ctrl,
                                      _pulseCtrl,
                                      _openPlayer,
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                  _sectionTitle('Today'),
                                  const SizedBox(height: 8),
                                  ...ctrl.today.asMap().entries.map((e) {
                                    final row =
                                        Map<String, dynamic>.from(e.value);
                                    final idx = e.key;
                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: _todayCard(
                                        row,
                                        idx,
                                        _openPlayer,
                                      ),
                                    );
                                  }),
                                  if (ctrl.upcoming.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    _sectionTitle('Upcoming'),
                                    const SizedBox(height: 8),
                                    ...ctrl.upcoming.map((raw) {
                                      final row =
                                          Map<String, dynamic>.from(raw);
                                      return _upcomingRow(row, _openPlayer);
                                    }),
                                  ],
                                ],
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  bool _allEmpty(StudentLiveController c) {
    return c.liveNow.isEmpty && c.today.isEmpty && c.upcoming.isEmpty;
  }
}

Widget _sectionTitle(String t) {
  return Text(
    t,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
    ),
  );
}

Widget _liveNowSection(
  StudentLiveController ctrl,
  AnimationController pulse,
  void Function(int id, {Map<String, String>? meta}) openPlayer,
) {
  final row = Map<String, dynamic>.from(ctrl.liveNow.first);
  final id = (row['id'] as num?)?.toInt() ?? 0;
  final title = '${row['title'] ?? ''}';
  final subject = '${row['subject'] ?? ''}';
  final teacher = '${row['teacher_name'] ?? ''}';
  final count = (row['student_count'] as num?)?.toInt() ?? 0;

  return AnimatedBuilder(
    animation: pulse,
    builder: (_, __) {
      final o = 0.78 + (pulse.value * 0.22);
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: o),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.red.withValues(alpha: 0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'LIVE NOW',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (subject.isNotEmpty)
              Text(
                subject,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.95),
                  fontWeight: FontWeight.w600,
                ),
              ),
            if (teacher.isNotEmpty)
              Text(
                teacher,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 13,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              '$count students watching',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: id > 0
                    ? () => openPlayer(
                          id,
                          meta: {
                            'title': title,
                            'subject': subject,
                            'teacher': teacher,
                          },
                        )
                    : null,
                child: const Text(
                  'JOIN NOW',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

Widget _todayCard(
  Map<String, dynamic> row,
  int dotIndex,
  void Function(int id, {Map<String, String>? meta}) openPlayer,
) {
  final id = (row['id'] as num?)?.toInt() ?? 0;
  final title = '${row['title'] ?? ''}';
  final subject = '${row['subject'] ?? ''}';
  final teacher = '${row['teacher_name'] ?? ''}';
  final start = '${row['start_time'] ?? ''}';
  final dur = (row['duration_minutes'] as num?)?.toInt() ?? 60;
  final status = '${row['status'] ?? 'scheduled'}';
  final soon = status == 'starting_soon';

  return Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: Colors.grey.shade300),
    ),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: id > 0
          ? () => openPlayer(
                id,
                meta: {'title': title, 'subject': subject, 'teacher': teacher},
              )
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                color: subjectDotColor(dotIndex),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  if (teacher.isNotEmpty)
                    Text(
                      teacher,
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 13,
                      ),
                    ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '$start · $dur min',
                        style: TextStyle(
                          color: Colors.grey.shade800,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: soon
                              ? const Color(0xFFFFF7ED)
                              : Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          soon ? 'Starting soon' : 'Scheduled',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: soon
                                ? const Color(0xFFB45309)
                                : Colors.grey.shade700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _upcomingRow(
  Map<String, dynamic> row,
  void Function(int id, {Map<String, String>? meta}) openPlayer,
) {
  final id = (row['id'] as num?)?.toInt() ?? 0;
  final title = '${row['title'] ?? ''}';
  final subject = '${row['subject'] ?? ''}';
  final teacher = '${row['teacher_name'] ?? ''}';
  final dur = (row['duration_minutes'] as num?)?.toInt() ?? 60;
  DateTime? dt;
  try {
    dt = DateTime.tryParse('${row['scheduled_at'] ?? ''}');
  } catch (_) {}
  final dateLabel =
      dt != null ? DateFormat('EEE d MMM · HH:mm').format(dt) : '';

  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Material(
      color: Colors.grey.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: id > 0
            ? () => openPlayer(
                  id,
                  meta: {'title': title, 'subject': subject, 'teacher': teacher},
                )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: Text(
                  dateLabel,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 13,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '$teacher · $dur min',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _ShimmerBlock extends StatelessWidget {
  const _ShimmerBlock();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Shimmer.fromColors(
        baseColor: Colors.grey.shade300,
        highlightColor: Colors.grey.shade100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            const SizedBox(height: 20),
            Container(height: 22, width: 120, color: Colors.white),
            const SizedBox(height: 12),
            Container(height: 88, color: Colors.white),
            const SizedBox(height: 10),
            Container(height: 88, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

typedef LiveCoursesScreen = StudentLiveScreen;
