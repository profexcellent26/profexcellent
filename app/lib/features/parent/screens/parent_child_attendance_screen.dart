import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/services/parent_service.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Read-only attendance from `/api/parent/attendance`.
class ParentChildAttendanceScreen extends StatefulWidget {
  const ParentChildAttendanceScreen({super.key, required this.childId});

  final int? childId;

  @override
  State<ParentChildAttendanceScreen> createState() =>
      _ParentChildAttendanceScreenState();
}

class _ParentChildAttendanceScreenState
    extends State<ParentChildAttendanceScreen> {
  bool _loading = false;
  Object? _err;
  Map<String, dynamic>? _summary;
  List<Map<String, dynamic>> _months = [];

  @override
  void didUpdateWidget(covariant ParentChildAttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) _fetch();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetch());
  }

  Future<void> _fetch() async {
    final id = widget.childId;
    if (id == null || id < 1) return;
    setState(() {
      _loading = true;
      _err = null;
    });
    try {
      final data = await locator<ParentService>().getAttendance(id);
      final s = data['summary'];
      _summary = s is Map ? Map<String, dynamic>.from(s) : null;
      final bm = data['by_month'];
      _months = bm is List
          ? bm.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
      _err = null;
    } catch (e) {
      _err = e;
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.childId;
    if (id == null || id < 1) {
      return const Center(child: Text('Select a child'));
    }
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator(color: _kPurple));
    }
    if (_err != null && _summary == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Could not load attendance'),
            TextButton(onPressed: _fetch, child: const Text('Retry')),
          ],
        ),
      );
    }
    final pct = '${_summary?['attendance_pct'] ?? '—'}';
    return Container(
      color: _kBg,
      child: RefreshIndicator(
        color: _kPurple,
        onRefresh: _fetch,
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.percent, color: _kPurple),
                    const SizedBox(width: 12),
                    Text(
                      'Attendance rate: $pct%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            ..._months.expand((bucket) {
              final sessions = bucket['sessions'];
              final list = sessions is List ? sessions : const [];
              return [
                Text(
                  '${bucket['month'] ?? ''}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                ...list.map<Widget>((sess) {
                  if (sess is! Map) return const SizedBox.shrink();
                  final m = Map<String, dynamic>.from(sess);
                  return Card(
                    child: ListTile(
                      title: Text('${m['subject'] ?? ''}'),
                      subtitle: Text('${m['date'] ?? ''}'),
                      trailing: Chip(
                        label: Text('${m['status'] ?? ''}'),
                      ),
                    ),
                  );
                }),
              ];
            }),
          ],
        ),
      ),
    );
  }
}
