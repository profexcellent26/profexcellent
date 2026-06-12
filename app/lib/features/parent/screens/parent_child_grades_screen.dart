import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/services/parent_service.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Read-only grades from `/api/parent/grades`.
class ParentChildGradesScreen extends StatefulWidget {
  const ParentChildGradesScreen({super.key, required this.childId});

  final int? childId;

  @override
  State<ParentChildGradesScreen> createState() =>
      _ParentChildGradesScreenState();
}

class _ParentChildGradesScreenState extends State<ParentChildGradesScreen> {
  bool _loading = false;
  Object? _err;
  List<Map<String, dynamic>> _subjects = [];
  double? _overall;

  @override
  void didUpdateWidget(covariant ParentChildGradesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.childId != widget.childId) {
      _fetch();
    }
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
      final data = await locator<ParentService>().getGrades(id);
      _overall = _dbl(data['overall_average']);
      final subs = data['subjects'];
      _subjects = subs is List
          ? subs.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : [];
      _err = null;
    } catch (e) {
      _err = e;
      _subjects = [];
    }
    setState(() => _loading = false);
  }

  static double? _dbl(dynamic v) =>
      v == null ? null : double.tryParse('$v'.trim());

  @override
  Widget build(BuildContext context) {
    final id = widget.childId;
    if (id == null || id < 1) {
      return const Center(child: Text('Select a child'));
    }
    if (_loading && _subjects.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _kPurple));
    }
    if (_err != null && _subjects.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Could not load grades'),
            TextButton(onPressed: _fetch, child: const Text('Retry')),
          ],
        ),
      );
    }
    return Container(
      color: _kBg,
      child: RefreshIndicator(
        color: _kPurple,
        onRefresh: _fetch,
        child: ListView(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (_overall != null)
              Card(
                child: ListTile(
                  title: const Text('Overall average (/20)'),
                  trailing: Text(
                    _overall!.toStringAsFixed(1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kPurple,
                      fontSize: 18,
                    ),
                  ),
                ),
              ),
            ..._subjects.map((s) {
              final subj = '${s['subject'] ?? ''}';
              final avg = _dbl(s['subject_average']);
              final exams = s['exams'];
              final examList = exams is List ? exams : const [];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  title: Text(subj),
                  subtitle: avg != null
                      ? Text('Average: ${avg.toStringAsFixed(1)}')
                      : null,
                  children: examList.map<Widget>((e) {
                    if (e is! Map) return const SizedBox.shrink();
                    final m = Map<String, dynamic>.from(e);
                    return ListTile(
                      dense: true,
                      title: Text('${m['title'] ?? ''}'),
                      subtitle: Text('${m['date'] ?? ''}'),
                      trailing: Text(
                        '${m['grade'] ?? ''} / ${m['max_grade'] ?? ''}',
                      ),
                    );
                  }).toList(),
                ),
              );
            }),
            if (_subjects.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'No grades yet',
                  style: TextStyle(color: Colors.grey.shade600),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
