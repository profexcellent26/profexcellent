import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/features/student/controllers/student_attendance_controller.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Attendance history from Teacher Panel marks.
class StudentAttendanceScreen extends StatefulWidget {
  const StudentAttendanceScreen({super.key});

  @override
  State<StudentAttendanceScreen> createState() =>
      _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen> {
  final ScrollController _scroll = ScrollController();
  final Map<String, GlobalKey> _rowKeys = {};
  DateTime _calendarMonth = DateTime(DateTime.now().year, DateTime.now().month);
  bool _calendarOpen = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<StudentAttendanceController>().loadAttendance();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  GlobalKey _keyForDate(String ymd) =>
      _rowKeys.putIfAbsent(ymd, GlobalKey.new);

  Map<String, String> _statusByDate(List<Map<String, dynamic>> byMonth) {
    final m = <String, String>{};
    for (final bucket in byMonth) {
      final sessions = bucket['sessions'];
      if (sessions is! List) continue;
      for (final s in sessions.whereType<Map>()) {
        final sm = Map<String, dynamic>.from(s);
        final d = '${sm['date'] ?? ''}'.trim();
        if (d.length >= 10) {
          m[d.substring(0, 10)] = '${sm['status'] ?? 'present'}'.trim();
        }
      }
    }
    return m;
  }

  void _scrollToDate(String ymd) {
    final key = _rowKeys[ymd];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('Attendance'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
      ),
      body: Consumer<StudentAttendanceController>(
        builder: (context, ctrl, _) {
          if (ctrl.isLoading && ctrl.byMonth.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: _kPurple));
          }
          if (ctrl.error != null && ctrl.byMonth.isEmpty && ctrl.summary.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Could not load attendance',
                      style: Theme.of(context).textTheme.titleMedium),
                  TextButton(
                    onPressed: () => ctrl.loadAttendance(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final summary = ctrl.summary;
          final pct = _int(summary['attendance_pct']);
          final total = _int(summary['total_sessions']);
          final present = _int(summary['present']);
          final late = _int(summary['late']);
          final absent = _int(summary['absent']);

          final pctColor = pct >= 80
              ? Colors.green.shade700
              : (pct >= 60 ? Colors.amber.shade900 : Colors.red.shade700);

          final statusByDate = _statusByDate(ctrl.byMonth);

          return RefreshIndicator(
            color: _kPurple,
            onRefresh: () => ctrl.refresh(),
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: _SummaryCard(
                      pct: pct,
                      total: total,
                      present: present,
                      late: late,
                      absent: absent,
                      pctColor: pctColor,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: ExpansionTile(
                        initiallyExpanded: _calendarOpen,
                        onExpansionChanged: (v) => setState(() => _calendarOpen = v),
                        title: const Text(
                          'Calendar',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                            child: _MonthCalendar(
                              month: _calendarMonth,
                              statusByDate: statusByDate,
                              onPrev: () => setState(() {
                                _calendarMonth = DateTime(
                                  _calendarMonth.year,
                                  _calendarMonth.month - 1,
                                );
                              }),
                              onNext: () => setState(() {
                                _calendarMonth = DateTime(
                                  _calendarMonth.year,
                                  _calendarMonth.month + 1,
                                );
                              }),
                              onSelectDay: (ymd) {
                                if (statusByDate.containsKey(ymd)) {
                                  _scrollToDate(ymd);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                ..._buildMonthSections(context, ctrl.byMonth),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildMonthSections(
    BuildContext context,
    List<Map<String, dynamic>> byMonth,
  ) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final out = <Widget>[];
    for (final bucket in byMonth) {
      final mk = '${bucket['month'] ?? ''}'.trim();
      if (mk.length < 7) continue;
      final sessions = bucket['sessions'];
      final list = sessions is List
          ? sessions.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : <Map<String, dynamic>>[];

      final presentM =
          list.where((s) => '${s['status']}' == 'present').length;
      final monthPct =
          list.isEmpty ? 0 : (100 * presentM / list.length).round();

      DateTime? monthDt;
      try {
        monthDt = DateTime(int.parse(mk.substring(0, 4)), int.parse(mk.substring(5, 7)));
      } catch (_) {
        monthDt = null;
      }
      final header = monthDt != null
          ? DateFormat('MMMM yyyy', locale).format(monthDt)
          : mk;

      out.add(
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    header,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  '$monthPct%',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: monthPct >= 80
                        ? Colors.green.shade700
                        : (monthPct >= 60
                            ? Colors.amber.shade900
                            : Colors.red.shade700),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      for (final s in list) {
        final dateStr = '${s['date'] ?? ''}'.trim();
        final ymd = dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr;
        final key = _keyForDate(ymd);
        out.add(
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: _SessionRow(
                key: key,
                session: s,
                locale: locale,
              ),
            ),
          ),
        );
      }
    }
    return out;
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.pct,
    required this.total,
    required this.present,
    required this.late,
    required this.absent,
    required this.pctColor,
  });

  final int pct;
  final int total;
  final int present;
  final int late;
  final int absent;
  final Color pctColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$pct%',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w800,
                color: pctColor,
                height: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Attendance rate',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _chip(
                    '✅ Present',
                    '$present',
                    Colors.green.shade700,
                    Colors.green.withValues(alpha: 0.12),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _chip(
                    '⏰ Late',
                    '$late',
                    Colors.amber.shade900,
                    Colors.amber.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _chip(
                    '❌ Absent',
                    '$absent',
                    Colors.red.shade700,
                    Colors.red.withValues(alpha: 0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: total > 0 ? pct / 100 : 0,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                color: pctColor,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '$total sessions recorded',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String title, String value, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(fontSize: 11, color: fg, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            '$value sessions',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade800),
          ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    super.key,
    required this.session,
    required this.locale,
  });

  final Map<String, dynamic> session;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final status = '${session['status'] ?? 'present'}'.trim();
    final title = '${session['session_title'] ?? 'Session'}';
    final subject = '${session['subject'] ?? ''}'.trim();
    final dateStr = '${session['date'] ?? ''}'.trim();
    DateTime? d;
    if (dateStr.length >= 10) {
      d = DateTime.tryParse(dateStr.substring(0, 10));
    }
    final dateLabel = d == null
        ? dateStr
        : DateFormat('EEE d MMM', locale).format(d);

    final circle = _statusCircle(status);

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            circle,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  if (subject.isNotEmpty)
                    Text(
                      subject,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                ],
              ),
            ),
            Text(
              dateLabel,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusCircle(String status) {
    Color bg;
    Widget icon;
    switch (status) {
      case 'late':
        bg = Colors.amber.shade600;
        icon = const Icon(Icons.schedule, color: Colors.white, size: 16);
        break;
      case 'absent':
        bg = Colors.red.shade600;
        icon = const Icon(Icons.close, color: Colors.white, size: 16);
        break;
      default:
        bg = Colors.green.shade600;
        icon = const Icon(Icons.check, color: Colors.white, size: 16);
    }
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(child: icon),
    );
  }
}

class _MonthCalendar extends StatelessWidget {
  const _MonthCalendar({
    required this.month,
    required this.statusByDate,
    required this.onPrev,
    required this.onNext,
    required this.onSelectDay,
  });

  final DateTime month;
  final Map<String, String> statusByDate;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final void Function(String ymd) onSelectDay;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final title = DateFormat('MMMM yyyy', locale).format(month);
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final pad = first.weekday - 1;

    return Column(
      children: [
        Row(
          children: [
            IconButton(onPressed: onPrev, icon: const Icon(Icons.chevron_left)),
            Expanded(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
              ),
            ),
            IconButton(onPressed: onNext, icon: const Icon(Icons.chevron_right)),
          ],
        ),
        Row(
          children: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']
              .map((d) => Expanded(
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            mainAxisSpacing: 6,
            crossAxisSpacing: 4,
          ),
          itemCount: pad + daysInMonth,
          itemBuilder: (context, i) {
            if (i < pad) {
              return const SizedBox.shrink();
            }
            final day = i - pad + 1;
            final dt = DateTime(month.year, month.month, day);
            final ymd =
                '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
            final st = statusByDate[ymd];
            Color dot;
            if (st == null) {
              dot = Colors.grey.shade400;
            } else {
              switch (st) {
                case 'late':
                  dot = Colors.amber.shade700;
                  break;
                case 'absent':
                  dot = Colors.red.shade600;
                  break;
                default:
                  dot = Colors.green.shade600;
              }
            }
            return InkWell(
              onTap: st != null ? () => onSelectDay(ymd) : null,
              borderRadius: BorderRadius.circular(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dot,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

int _int(dynamic v) {
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse('$v') ?? 0;
}
