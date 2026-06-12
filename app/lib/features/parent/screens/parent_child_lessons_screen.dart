import 'package:flutter/material.dart';
import 'package:profexcellent/features/parent/services/parent_service.dart';
import 'package:profexcellent/locator.dart';

const Color _kPurple = Color(0xFF534AB7);
const Color _kBg = Color(0xFFF5F4F8);

/// Read-only lessons list from `/api/parent/lessons`.
class ParentChildLessonsScreen extends StatefulWidget {
  const ParentChildLessonsScreen({super.key, required this.childId});

  final int? childId;

  @override
  State<ParentChildLessonsScreen> createState() =>
      _ParentChildLessonsScreenState();
}

class _ParentChildLessonsScreenState extends State<ParentChildLessonsScreen> {
  bool _loading = false;
  Object? _err;
  List<Map<String, dynamic>> _items = [];

  @override
  void didUpdateWidget(covariant ParentChildLessonsScreen oldWidget) {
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
      _items = await locator<ParentService>().getLessons(id);
      _err = null;
    } catch (e) {
      _err = e;
      _items = [];
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.childId;
    if (id == null || id < 1) {
      return const Center(child: Text('Select a child'));
    }
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _kPurple));
    }
    if (_err != null && _items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Could not load lessons'),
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
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: _items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final row = _items[i];
            return Card(
              child: ListTile(
                title: Text('${row['title'] ?? ''}'),
                subtitle: Text(
                  '${row['subject'] ?? ''} · ${row['date'] ?? ''}',
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            );
          },
        ),
      ),
    );
  }
}
