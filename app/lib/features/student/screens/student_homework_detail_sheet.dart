import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:profexcellent/features/student/models/homework_model.dart';
import 'package:profexcellent/features/student/services/student_homework_service.dart';
import 'package:profexcellent/features/student/utils/student_lesson_asset_uri.dart';
import 'package:profexcellent/locator.dart';
import 'package:url_launcher/url_launcher.dart';

const Color _kBrandPurple = Color(0xFF534AB7);

/// Draggable bottom sheet with homework detail + submission UI.
class StudentHomeworkDetailSheet extends StatefulWidget {
  const StudentHomeworkDetailSheet({
    super.key,
    required this.homeworkId,
    this.preview,
  });

  final int homeworkId;
  final HomeworkModel? preview;

  @override
  State<StudentHomeworkDetailSheet> createState() =>
      _StudentHomeworkDetailSheetState();
}

class _StudentHomeworkDetailSheetState extends State<StudentHomeworkDetailSheet> {
  HomeworkModel? _detail;
  bool _loading = true;
  Object? _error;
  bool _submitting = false;

  final _textCtrl = TextEditingController();
  File? _pickedFile;
  String? _pickedName;

  StudentHomeworkService get _service => locator<StudentHomeworkService>();

  @override
  void initState() {
    super.initState();
    _detail = widget.preview;
    if (_detail != null) {
      _textCtrl.text = _detail!.textAnswer ?? '';
    }
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await _service.getHomeworkDetail(widget.homeworkId);
      final m = HomeworkModel.fromApiDetailJson(json);
      if (!mounted) return;
      setState(() {
        _detail = m;
        _loading = false;
        _textCtrl.text = m.textAnswer ?? '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles(withData: false);
    if (res == null || res.files.isEmpty) return;
    final f = res.files.single;
    final path = f.path;
    if (path == null || path.isEmpty) return;
    setState(() {
      _pickedFile = File(path);
      _pickedName = f.name;
    });
  }

  Future<void> _submit() async {
    final d = _detail;
    if (d == null) return;

    final text = _textCtrl.text.trim();
    final hasInput =
        text.isNotEmpty || _pickedFile != null || (d.filePath != null && d.filePath!.isNotEmpty);

    if (!hasInput) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a text answer or attach a file.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final json = await _service.submitHomework(
        widget.homeworkId,
        textAnswer: text.isNotEmpty ? text : null,
        file: _pickedFile,
      );
      if (!mounted) return;
      final m = HomeworkModel.fromApiDetailJson(json);
      setState(() {
        _detail = m;
        _submitting = false;
        _pickedFile = null;
        _pickedName = null;
        _textCtrl.text = m.textAnswer ?? '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submit failed: $e')),
      );
    }
  }

  Color _dueColor() {
    final d = _detail;
    if (d == null) return Colors.grey.shade700;
    if (d.status == 'submitted') return Colors.green.shade700;
    final due = d.dueDateParsed;
    if (due == null) return Colors.grey.shade700;
    final today = DateTime.now();
    final d0 = DateTime(due.year, due.month, due.day);
    final t0 = DateTime(today.year, today.month, today.day);
    if (d0.isBefore(t0)) return Colors.red.shade700;
    if (d0.year == t0.year && d0.month == t0.month && d0.day == t0.day) {
      return Colors.amber.shade900;
    }
    return Colors.grey.shade800;
  }

  Future<void> _openUrl(String pathOrUrl) async {
    final uri = resolveStudentLessonAssetUri(pathOrUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open: $uri')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.35,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _buildBody(context, scrollController),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, ScrollController scrollController) {
    if (_loading && _detail == null) {
      return const Center(child: CircularProgressIndicator(color: _kBrandPurple));
    }
    if (_error != null && _detail == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Could not load detail', style: Theme.of(context).textTheme.titleMedium),
              TextButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    final d = _detail!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dueStr = d.dueDateParsed != null
        ? DateFormat.yMMMd(locale).format(d.dueDateParsed!)
        : d.dueDateYmd;

    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                d.subject.isEmpty ? 'Subject' : d.subject,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                d.title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          d.teacherName,
          style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
        ),
        const SizedBox(height: 4),
        Text(
          'Due $dueStr',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _dueColor(),
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: _statusChip(d.status),
        ),
        const SizedBox(height: 20),
        Text(
          'Instructions',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Text(
          d.description.isEmpty ? '—' : d.description,
          style: TextStyle(fontSize: 15, height: 1.45, color: Colors.grey.shade800),
        ),
        if (d.attachments.isNotEmpty) ...[
          const SizedBox(height: 20),
          Text(
            'Teacher attachments',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          ...d.attachments.map((a) {
            final name = '${a['name'] ?? 'File'}';
            final url = '${a['url'] ?? ''}'.trim();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: url.isEmpty ? null : () => _openUrl(url),
                child: Row(
                  children: [
                    Icon(Icons.attach_file, size: 18, color: _kBrandPurple),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          color: _kBrandPurple,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
        const SizedBox(height: 24),
        const Divider(),
        const SizedBox(height: 12),
        if (d.status != 'submitted') ...[
          const Text(
            'Your submission',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _textCtrl,
            minLines: 3,
            maxLines: 8,
            decoration: const InputDecoration(
              hintText: 'Write your answer (optional if you attach a file)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _submitting ? null : _pickFile,
              icon: const Icon(Icons.attach_file_outlined),
              label: const Text('Attach file'),
            ),
          ),
          if (_pickedName != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _pickedName!,
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade800),
                  ),
                ),
                IconButton(
                  onPressed: _submitting
                      ? null
                      : () => setState(() {
                            _pickedFile = null;
                            _pickedName = null;
                          }),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _kBrandPurple,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Submit homework'),
            ),
          ),
        ] else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.check_circle, color: Colors.green.shade700, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.submittedAt != null
                            ? 'Submitted on ${DateFormat('yMMMd · HH:mm', locale).format(d.submittedAt!.toLocal())}'
                            : 'Submitted',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.green.shade800,
                        ),
                      ),
                      if ((d.textAnswer ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          d.textAnswer!.trim(),
                          style: const TextStyle(height: 1.4),
                        ),
                      ],
                      if (d.filePath != null && d.filePath!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => _openUrl(d.filePath!),
                          child: Row(
                            children: [
                              Icon(Icons.download_outlined,
                                  size: 18, color: _kBrandPurple),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  d.fileName ?? 'Your file',
                                  style: const TextStyle(
                                    color: _kBrandPurple,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        if ((d.teacherFeedback ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _kBrandPurple, width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.teacherName.isEmpty ? 'Teacher feedback' : d.teacherName,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  d.teacherFeedback!.trim(),
                  style: const TextStyle(height: 1.4),
                ),
                if (d.grade != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    'Grade: ${d.grade!.toStringAsFixed(2)}',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade800,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _statusChip(String status) {
    late Color bg;
    late Color fg;
    late String label;
    switch (status) {
      case 'submitted':
        bg = Colors.green.withValues(alpha: 0.15);
        fg = Colors.green.shade800;
        label = 'Submitted';
        break;
      case 'overdue':
        bg = Colors.red.withValues(alpha: 0.12);
        fg = Colors.red.shade800;
        label = 'Overdue';
        break;
      default:
        bg = Colors.amber.withValues(alpha: 0.18);
        fg = Colors.amber.shade900;
        label = 'Pending';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}
