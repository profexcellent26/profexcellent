import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/student/controllers/student_grades_controller.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Centre élève grades from Teacher Panel grade entries.
class StudentGradesScreen extends StatefulWidget {
  const StudentGradesScreen({super.key});

  @override
  State<StudentGradesScreen> createState() => _StudentGradesScreenState();
}

class _StudentGradesScreenState extends State<StudentGradesScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StudentGradesController>().loadGrades();
    });
  }

  @override
  void dispose() {
    _tabController?.dispose();
    super.dispose();
  }

  void _syncTabs(int subjectCount) {
    final len = subjectCount <= 0 ? 1 : subjectCount;
    if (_tabController == null || _tabController!.length != len) {
      _tabController?.dispose();
      _tabController = TabController(length: len, vsync: this);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<StudentGradesController>(
      builder: (context, ctrl, _) {
        final subs = ctrl.subjects;
        _syncTabs(subs.length);

        return Scaffold(
          backgroundColor: _kBg,
          appBar: AppBar(
            title: const Text('Grades'),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black87,
            elevation: 0,
          ),
          body: ctrl.isLoading && subs.isEmpty
              ? const Center(child: CircularProgressIndicator(color: _kPurple))
              : ctrl.error != null && subs.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Could not load grades',
                                style: Theme.of(context).textTheme.titleMedium),
                            TextButton(
                              onPressed: () => ctrl.loadGrades(),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      color: _kPurple,
                      onRefresh: () => ctrl.refresh(),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                              child: _OverallCard(
                                overall: ctrl.overallAverage,
                                subjects: subs,
                              ),
                            ),
                          ),
                          if (subs.isEmpty)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: Center(
                                child: Text(
                                  'No grades yet',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ),
                            )
                          else ...[
                            SliverToBoxAdapter(
                              child: TabBar(
                                controller: _tabController!,
                                isScrollable: true,
                                labelColor: _kPurple,
                                unselectedLabelColor: Colors.grey.shade600,
                                indicatorColor: _kPurple,
                                tabs: [
                                  for (final s in subs)
                                    Tab(
                                      child: _SubjectTabLabel(subject: s),
                                    ),
                                ],
                              ),
                            ),
                            SliverFillRemaining(
                              child: TabBarView(
                                controller: _tabController!,
                                children: [
                                  for (final s in subs)
                                    _SubjectExamsPanel(subject: s),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
        );
      },
    );
  }
}

class _SubjectTabLabel extends StatelessWidget {
  const _SubjectTabLabel({required this.subject});

  final Map<String, dynamic> subject;

  @override
  Widget build(BuildContext context) {
    final name = '${subject['subject'] ?? ''}'.trim().isEmpty
        ? 'Subject'
        : '${subject['subject']}';
    final avg = subject['subject_average'];
    final avgStr = avg == null ? '' : '${avg is num ? avg.toStringAsFixed(1) : avg}/20';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
          if (avgStr.isNotEmpty)
            Text(
              avgStr,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
            ),
        ],
      ),
    );
  }
}

class _OverallCard extends StatelessWidget {
  const _OverallCard({
    required this.overall,
    required this.subjects,
  });

  final double? overall;
  final List<Map<String, dynamic>> subjects;

  @override
  Widget build(BuildContext context) {
    final exams = _flattenExams(subjects);
    final totalExams = exams.length;
    double? best;
    double? low;
    for (final e in exams) {
      final g = _normOn20(e);
      if (g == null) continue;
      final b = best;
      final l = low;
      best = b == null ? g : (g > b ? g : b);
      low = l == null ? g : (g < l ? g : l);
    }

    final ov = overall == null ? '—' : '${overall!.toStringAsFixed(1)}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kPurple,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                ov,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 6, left: 4),
                child: Text(
                  '/20',
                  style: TextStyle(color: Colors.white70, fontSize: 18),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Across all subjects',
            style: TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _miniStat(context, 'Exams', '$totalExams'),
              _miniStat(
                context,
                'Best',
                best == null ? '—' : '${best.toStringAsFixed(1)}',
              ),
              _miniStat(
                context,
                'Lowest',
                low == null ? '—' : '${low.toStringAsFixed(1)}',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<Map<String, dynamic>> _flattenExams(List<Map<String, dynamic>> subjects) {
  final out = <Map<String, dynamic>>[];
  for (final s in subjects) {
    final ex = s['exams'];
    if (ex is List) {
      for (final e in ex.whereType<Map>()) {
        out.add(Map<String, dynamic>.from(e));
      }
    }
  }
  return out;
}

double? _normOn20(Map<String, dynamic> e) {
  final score = e['grade'];
  final max = e['max_grade'] ?? 20;
  final sc = score is num ? score.toDouble() : double.tryParse('$score');
  final mx = max is num ? max.toDouble() : double.tryParse('$max') ?? 20;
  if (sc == null || mx <= 0) return null;
  return sc / mx * 20;
}

class _SubjectExamsPanel extends StatelessWidget {
  const _SubjectExamsPanel({required this.subject});

  final Map<String, dynamic> subject;

  @override
  Widget build(BuildContext context) {
    final exams = subject['exams'];
    final list = exams is List
        ? exams.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
        : <Map<String, dynamic>>[];
    final avg = subject['subject_average'];
    final avgNum = avg is num ? avg.toDouble() : double.tryParse('$avg');
    final avgColor = _avgColor(avgNum);

    if (list.isEmpty) {
      return Center(
        child: Text(
          'No exams yet for this subject',
          style: TextStyle(color: Colors.grey.shade600),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        Row(
          children: [
            Text(
              avgNum == null ? '—' : '${avgNum.toStringAsFixed(1)}/20',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: avgColor,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${list.length} exam${list.length == 1 ? '' : 's'}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...list.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _ExamCard(exam: e),
            )),
      ],
    );
  }

  Color _avgColor(double? v) {
    if (v == null) return Colors.grey.shade700;
    if (v >= 14) return Colors.green.shade700;
    if (v >= 10) return Colors.amber.shade900;
    return Colors.red.shade700;
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.exam});

  final Map<String, dynamic> exam;

  @override
  Widget build(BuildContext context) {
    final status = '${exam['status'] ?? ''}'.trim();
    final strip = _statusStripColor(status);
    final grade = exam['grade'];
    final maxG = exam['max_grade'] ?? 20;
    final title = '${exam['title'] ?? 'Exam'}';
    final dateRaw = '${exam['date'] ?? ''}';
    final dateLabel = _formatDate(context, dateRaw);
    final classAvg = exam['class_average'];
    final comment = exam['comment'];

    return Material(
      color: Colors.white,
      elevation: 1.5,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: strip,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      dateLabel,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${grade is num ? grade.toStringAsFixed(grade % 1 == 0 ? 0 : 1) : grade}',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4, left: 4),
                          child: Text(
                            '/${maxG is num ? maxG.toStringAsFixed(maxG % 1 == 0 ? 0 : 1) : maxG}',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ),
                        const Spacer(),
                        _statusBadge(status),
                      ],
                    ),
                    if (classAvg != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Class avg: ${classAvg is num ? classAvg.toStringAsFixed(1) : classAvg}',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                    if (comment != null && '$comment'.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        '$comment',
                        style: TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusStripColor(String status) {
    switch (status) {
      case 'pass':
        return Colors.green.shade600;
      case 'average':
        return Colors.amber.shade700;
      default:
        return Colors.red.shade600;
    }
  }

  Widget _statusBadge(String status) {
    late String label;
    late Color bg;
    late Color fg;
    switch (status) {
      case 'pass':
        label = 'Pass';
        bg = Colors.green.withValues(alpha: 0.15);
        fg = Colors.green.shade800;
        break;
      case 'average':
        label = 'Average';
        bg = Colors.amber.withValues(alpha: 0.2);
        fg = Colors.amber.shade900;
        break;
      default:
        label = 'At risk';
        bg = Colors.red.withValues(alpha: 0.12);
        fg = Colors.red.shade800;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  String _formatDate(BuildContext context, String ymd) {
    if (ymd.length < 10) return ymd;
    final d = DateTime.tryParse(ymd.substring(0, 10));
    if (d == null) return ymd;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DateFormat.yMMMd(locale).format(d);
  }
}
